;; FashChain Authentication Contract
;; This contract manages authentication certificates, verifies item authenticity,
;; and manages authorized authenticators and brands

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ALREADY-EXISTS (err u201))
(define-constant ERR-NOT-FOUND (err u202))
(define-constant ERR-INVALID-INPUT (err u203))
(define-constant ERR-CERTIFICATE-EXPIRED (err u204))
(define-constant ERR-CERTIFICATE-REVOKED (err u205))
(define-constant ERR-ITEM-NOT-FOUND (err u206))
(define-constant ERR-ALREADY-CERTIFIED (err u207))

;; Contract admin - can manage authenticators
(define-data-var contract-admin principal tx-sender)
(define-data-var next-certificate-id uint u1)
(define-data-var next-brand-id uint u1)

;; Authentication certificate structure
(define-map authentication-certificates
    uint ;; certificate-id
    {
        item-id: uint,
        authenticator: principal,
        issue-date: uint,
        expiry-date: (optional uint),
        is-valid: bool,
        certificate-type: (string-ascii 50),
        authenticity-score: uint, ;; 1-100 scale
        verification-method: (string-ascii 100),
        notes: (string-ascii 500)
    }
)

;; Authorized authenticators who can issue certificates
(define-map authorized-authenticators
    principal
    {
        name: (string-ascii 100),
        specialization: (string-ascii 100),
        certification-level: uint, ;; 1-5 scale
        authorized-date: uint,
        total-certifications: uint,
        is-active: bool
    }
)

;; Brand registry for luxury fashion brands
(define-map registered-brands
    uint ;; brand-id
    {
        brand-name: (string-ascii 100),
        brand-owner: principal,
        registration-date: uint,
        is-verified: bool,
        country-of-origin: (string-ascii 50),
        website: (optional (string-ascii 200)),
        contact-email: (optional (string-ascii 100))
    }
)

;; Brand name to ID mapping
(define-map brand-name-registry
    (string-ascii 100)
    uint ;; brand-id
)

;; Item to certificate mapping (one certificate per item)
(define-map item-certificates
    uint ;; item-id
    uint ;; certificate-id
)

;; Authenticator performance tracking
(define-map authenticator-stats
    principal
    {
        total-issued: uint,
        revoked-certificates: uint,
        average-score: uint,
        last-activity: uint
    }
)

;; Certificate revocation log
(define-map revocation-log
    uint ;; certificate-id
    {
        revoked-by: principal,
        revocation-date: uint,
        reason: (string-ascii 200)
    }
)

;; Public functions

;; Issue an authentication certificate (only authorized authenticators)
(define-public (issue-certificate
    (item-id uint)
    (certificate-type (string-ascii 50))
    (authenticity-score uint)
    (verification-method (string-ascii 100))
    (notes (string-ascii 500))
    (expiry-days (optional uint)))
    (let
        (
            (certificate-id (var-get next-certificate-id))
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
            (expiry-date (match expiry-days
                days (some (+ current-time (* days u86400))) ;; days to seconds
                none))
        )
        ;; Check if authenticator is authorized
        (asserts! (is-authorized-authenticator tx-sender) ERR-NOT-AUTHORIZED)
        ;; Validate authenticity score (1-100)
        (asserts! (and (>= authenticity-score u1) (<= authenticity-score u100)) ERR-INVALID-INPUT)
        ;; Check if item already has a certificate
        (asserts! (is-none (map-get? item-certificates item-id)) ERR-ALREADY-CERTIFIED)
        ;; Validate inputs
        (asserts! (and (> (len certificate-type) u0) (> (len verification-method) u0)) ERR-INVALID-INPUT)
        
        ;; Create authentication certificate
        (map-set authentication-certificates certificate-id
            {
                item-id: item-id,
                authenticator: tx-sender,
                issue-date: current-time,
                expiry-date: expiry-date,
                is-valid: true,
                certificate-type: certificate-type,
                authenticity-score: authenticity-score,
                verification-method: verification-method,
                notes: notes
            }
        )
        
        ;; Map item to certificate
        (map-set item-certificates item-id certificate-id)
        
        ;; Update authenticator stats
        (let
            (
                (current-stats (default-to
                    { total-issued: u0, revoked-certificates: u0, average-score: u0, last-activity: u0 }
                    (map-get? authenticator-stats tx-sender)
                ))
                (new-total (+ (get total-issued current-stats) u1))
                (new-avg (/ (+ (* (get average-score current-stats) (get total-issued current-stats)) authenticity-score) new-total))
            )
            (map-set authenticator-stats tx-sender
                (merge current-stats
                    {
                        total-issued: new-total,
                        average-score: new-avg,
                        last-activity: current-time
                    }
                )
            )
        )
        
        ;; Update authenticator certification count
        (let ((auth-info (unwrap-panic (map-get? authorized-authenticators tx-sender))))
            (map-set authorized-authenticators tx-sender
                (merge auth-info { total-certifications: (+ (get total-certifications auth-info) u1) })
            )
        )
        
        ;; Increment certificate ID
        (var-set next-certificate-id (+ certificate-id u1))
        
        (ok certificate-id)
    )
)

;; Revoke a certificate (only issuer or admin)
(define-public (revoke-certificate
    (certificate-id uint)
    (reason (string-ascii 200)))
    (let
        (
            (certificate (unwrap! (map-get? authentication-certificates certificate-id) ERR-NOT-FOUND))
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
            (authenticator (get authenticator certificate))
        )
        ;; Check if sender is certificate issuer or admin
        (asserts! (or (is-eq tx-sender authenticator) (is-eq tx-sender (var-get contract-admin))) ERR-NOT-AUTHORIZED)
        ;; Check if certificate is currently valid
        (asserts! (get is-valid certificate) ERR-CERTIFICATE-REVOKED)
        
        ;; Revoke certificate
        (map-set authentication-certificates certificate-id
            (merge certificate { is-valid: false })
        )
        
        ;; Log revocation
        (map-set revocation-log certificate-id
            {
                revoked-by: tx-sender,
                revocation-date: current-time,
                reason: reason
            }
        )
        
        ;; Update authenticator stats
        (let
            (
                (current-stats (default-to
                    { total-issued: u0, revoked-certificates: u0, average-score: u0, last-activity: u0 }
                    (map-get? authenticator-stats authenticator)
                ))
            )
            (map-set authenticator-stats authenticator
                (merge current-stats
                    {
                        revoked-certificates: (+ (get revoked-certificates current-stats) u1),
                        last-activity: current-time
                    }
                )
            )
        )
        
        (ok true)
    )
)

;; Authorize an authenticator (only admin)
(define-public (authorize-authenticator
    (authenticator principal)
    (name (string-ascii 100))
    (specialization (string-ascii 100))
    (certification-level uint))
    (let
        (
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        )
        ;; Check if sender is admin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
        ;; Validate certification level (1-5)
        (asserts! (and (>= certification-level u1) (<= certification-level u5)) ERR-INVALID-INPUT)
        ;; Validate inputs
        (asserts! (and (> (len name) u0) (> (len specialization) u0)) ERR-INVALID-INPUT)
        
        ;; Add authenticator
        (map-set authorized-authenticators authenticator
            {
                name: name,
                specialization: specialization,
                certification-level: certification-level,
                authorized-date: current-time,
                total-certifications: u0,
                is-active: true
            }
        )
        
        (ok true)
    )
)

;; Register a luxury brand (only admin)
(define-public (register-brand
    (brand-name (string-ascii 100))
    (brand-owner principal)
    (country-of-origin (string-ascii 50))
    (website (optional (string-ascii 200)))
    (contact-email (optional (string-ascii 100))))
    (let
        (
            (brand-id (var-get next-brand-id))
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        )
        ;; Check if sender is admin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
        ;; Check if brand name already exists
        (asserts! (is-none (map-get? brand-name-registry brand-name)) ERR-ALREADY-EXISTS)
        ;; Validate inputs
        (asserts! (and (> (len brand-name) u0) (> (len country-of-origin) u0)) ERR-INVALID-INPUT)
        
        ;; Register brand
        (map-set registered-brands brand-id
            {
                brand-name: brand-name,
                brand-owner: brand-owner,
                registration-date: current-time,
                is-verified: true,
                country-of-origin: country-of-origin,
                website: website,
                contact-email: contact-email
            }
        )
        
        ;; Add to brand name registry
        (map-set brand-name-registry brand-name brand-id)
        
        ;; Increment brand ID
        (var-set next-brand-id (+ brand-id u1))
        
        (ok brand-id)
    )
)

;; Deactivate authenticator (only admin)
(define-public (deactivate-authenticator (authenticator principal))
    (let
        (
            (auth-info (unwrap! (map-get? authorized-authenticators authenticator) ERR-NOT-FOUND))
        )
        ;; Check if sender is admin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
        
        ;; Deactivate authenticator
        (map-set authorized-authenticators authenticator (merge auth-info { is-active: false }))
        
        (ok true)
    )
)

;; Private helper functions

;; Check if a principal is an authorized authenticator
(define-private (is-authorized-authenticator (authenticator principal))
    (match (map-get? authorized-authenticators authenticator)
        auth-info (get is-active auth-info)
        false
    )
)

;; Check if certificate is expired
(define-private (is-certificate-expired (certificate-id uint))
    (match (map-get? authentication-certificates certificate-id)
        certificate
        (match (get expiry-date certificate)
            expiry (< expiry (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
            false)
        true
    )
)

;; Read-only functions

;; Get certificate details
(define-read-only (get-certificate-details (certificate-id uint))
    (map-get? authentication-certificates certificate-id)
)

;; Get certificate by item ID
(define-read-only (get-item-certificate (item-id uint))
    (match (map-get? item-certificates item-id)
        cert-id (map-get? authentication-certificates cert-id)
        none
    )
)

;; Verify item authenticity
(define-read-only (verify-item-authenticity (item-id uint))
    (match (map-get? item-certificates item-id)
        certificate-id
        (match (map-get? authentication-certificates certificate-id)
            certificate
            {
                is-authentic: (and (get is-valid certificate) (not (is-certificate-expired certificate-id))),
                authenticity-score: (get authenticity-score certificate),
                authenticator: (get authenticator certificate),
                issue-date: (get issue-date certificate)
            }
            { is-authentic: false, authenticity-score: u0, authenticator: tx-sender, issue-date: u0 }
        )
        { is-authentic: false, authenticity-score: u0, authenticator: tx-sender, issue-date: u0 }
    )
)

;; Get authenticator info
(define-read-only (get-authenticator-info (authenticator principal))
    (map-get? authorized-authenticators authenticator)
)

;; Get authenticator statistics
(define-read-only (get-authenticator-stats (authenticator principal))
    (map-get? authenticator-stats authenticator)
)

;; Get brand info by ID
(define-read-only (get-brand-info (brand-id uint))
    (map-get? registered-brands brand-id)
)

;; Get brand ID by name
(define-read-only (get-brand-by-name (brand-name (string-ascii 100)))
    (map-get? brand-name-registry brand-name)
)

;; Get revocation details
(define-read-only (get-revocation-details (certificate-id uint))
    (map-get? revocation-log certificate-id)
)

;; Check if item has valid certificate
(define-read-only (has-valid-certificate (item-id uint))
    (match (map-get? item-certificates item-id)
        certificate-id
        (match (map-get? authentication-certificates certificate-id)
            certificate (and (get is-valid certificate) (not (is-certificate-expired certificate-id)))
            false
        )
        false
    )
)

;; Get contract admin
(define-read-only (get-contract-admin)
    (var-get contract-admin)
)

;; Get next certificate ID
(define-read-only (get-next-certificate-id)
    (var-get next-certificate-id)
)

;; Get next brand ID
(define-read-only (get-next-brand-id)
    (var-get next-brand-id)
)

;; title: authentication
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

