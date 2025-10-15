;; FashChain Fashion Registry Contract
;; This contract manages the registration, ownership, and transfer of luxury fashion items
;; Each item is represented as a unique token with comprehensive metadata

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-NOT-OWNER (err u103))
(define-constant ERR-INVALID-INPUT (err u104))
(define-constant ERR-TRANSFER-FAILED (err u105))
(define-constant ERR-INVALID-STATUS (err u106))

;; Contract owner - can authorize manufacturers
(define-constant CONTRACT-OWNER tx-sender)

;; Data variables
(define-data-var next-item-id uint u1)
(define-data-var next-transfer-id uint u1)
(define-data-var contract-admin principal tx-sender)

;; Fashion item structure with comprehensive metadata
(define-map fashion-items
    uint ;; item-id
    {
        brand: (string-ascii 100),
        model: (string-ascii 100),
        serial-number: (string-ascii 50),
        category: (string-ascii 50),
        material: (string-ascii 200),
        color: (string-ascii 50),
        size: (string-ascii 20),
        manufacturing-date: uint,
        retail-price: uint,
        current-owner: principal,
        original-owner: principal,
        status: (string-ascii 20),
        is-authentic: bool,
        registration-date: uint
    }
)

;; Item ownership history tracking
(define-map ownership-history
    { item-id: uint, transfer-id: uint }
    {
        from-owner: principal,
        to-owner: principal,
        transfer-date: uint,
        transfer-price: (optional uint),
        notes: (optional (string-ascii 200))
    }
)

;; Owner's item collection
(define-map owner-items
    principal
    (list 100 uint)
)

;; Authorized manufacturers who can register items
(define-map authorized-manufacturers
    principal
    {
        brand-name: (string-ascii 100),
        authorized-date: uint,
        is-active: bool
    }
)

;; Item serial number uniqueness tracking
(define-map serial-registry
    (string-ascii 50)
    uint ;; item-id
)

;; Public functions

;; Register a new fashion item (only authorized manufacturers)
(define-public (register-item
    (brand (string-ascii 100))
    (model (string-ascii 100))
    (serial-number (string-ascii 50))
    (category (string-ascii 50))
    (material (string-ascii 200))
    (color (string-ascii 50))
    (size (string-ascii 20))
    (manufacturing-date uint)
    (retail-price uint)
    (owner principal))
    (let
        (
            (item-id (var-get next-item-id))
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        )
        ;; Check if manufacturer is authorized
        (asserts! (is-authorized-manufacturer tx-sender) ERR-NOT-AUTHORIZED)
        ;; Check if serial number already exists
        (asserts! (is-none (map-get? serial-registry serial-number)) ERR-ALREADY-EXISTS)
        ;; Validate inputs
        (asserts! (and (> (len brand) u0) (> (len model) u0) (> (len serial-number) u0)) ERR-INVALID-INPUT)
        
        ;; Create the fashion item
        (map-set fashion-items item-id
            {
                brand: brand,
                model: model,
                serial-number: serial-number,
                category: category,
                material: material,
                color: color,
                size: size,
                manufacturing-date: manufacturing-date,
                retail-price: retail-price,
                current-owner: owner,
                original-owner: owner,
                status: "new",
                is-authentic: true,
                registration-date: current-time
            }
        )
        
        ;; Register serial number
        (map-set serial-registry serial-number item-id)
        
        ;; Add to owner's collection
        (let ((current-items (default-to (list) (map-get? owner-items owner))))
            (map-set owner-items owner (unwrap-panic (as-max-len? (append current-items item-id) u100)))
        )
        
        ;; Increment item ID
        (var-set next-item-id (+ item-id u1))
        
        (ok item-id)
    )
)

;; Transfer ownership of an item
(define-public (transfer-ownership
    (item-id uint)
    (new-owner principal)
    (transfer-price (optional uint))
    (notes (optional (string-ascii 200))))
    (let
        (
            (item (unwrap! (map-get? fashion-items item-id) ERR-NOT-FOUND))
            (current-owner (get current-owner item))
            (transfer-id (var-get next-transfer-id))
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        )
        ;; Check if sender is current owner
        (asserts! (is-eq tx-sender current-owner) ERR-NOT-OWNER)
        ;; Check new owner is different
        (asserts! (not (is-eq current-owner new-owner)) ERR-INVALID-INPUT)
        
        ;; Update item owner
        (map-set fashion-items item-id (merge item { current-owner: new-owner }))
        
        ;; Record transfer in history
        (map-set ownership-history
            { item-id: item-id, transfer-id: transfer-id }
            {
                from-owner: current-owner,
                to-owner: new-owner,
                transfer-date: current-time,
                transfer-price: transfer-price,
                notes: notes
            }
        )
        
        ;; Remove from old owner's collection
        (let ((old-owner-items (default-to (list) (map-get? owner-items current-owner))))
            (map-set owner-items current-owner (filter remove-item-id old-owner-items))
        )
        
        ;; Add to new owner's collection
        (let ((new-owner-items (default-to (list) (map-get? owner-items new-owner))))
            (map-set owner-items new-owner (unwrap-panic (as-max-len? (append new-owner-items item-id) u100)))
        )
        
        ;; Increment transfer ID
        (var-set next-transfer-id (+ transfer-id u1))
        
        (ok transfer-id)
    )
)

;; Update item status (only owner can update)
(define-public (update-item-status (item-id uint) (new-status (string-ascii 20)))
    (let
        (
            (item (unwrap! (map-get? fashion-items item-id) ERR-NOT-FOUND))
            (current-owner (get current-owner item))
        )
        ;; Check if sender is current owner
        (asserts! (is-eq tx-sender current-owner) ERR-NOT-OWNER)
        ;; Validate status
        (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
        
        ;; Update item status
        (map-set fashion-items item-id (merge item { status: new-status }))
        
        (ok true)
    )
)

;; Authorize a manufacturer (only contract admin)
(define-public (authorize-manufacturer
    (manufacturer principal)
    (brand-name (string-ascii 100)))
    (let
        (
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        )
        ;; Check if sender is contract admin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
        ;; Validate inputs
        (asserts! (> (len brand-name) u0) ERR-INVALID-INPUT)
        
        ;; Add manufacturer
        (map-set authorized-manufacturers manufacturer
            {
                brand-name: brand-name,
                authorized-date: current-time,
                is-active: true
            }
        )
        
        (ok true)
    )
)

;; Revoke manufacturer authorization (only contract admin)
(define-public (revoke-manufacturer (manufacturer principal))
    (let
        (
            (auth-info (unwrap! (map-get? authorized-manufacturers manufacturer) ERR-NOT-FOUND))
        )
        ;; Check if sender is contract admin
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
        
        ;; Deactivate manufacturer
        (map-set authorized-manufacturers manufacturer (merge auth-info { is-active: false }))
        
        (ok true)
    )
)

;; Private helper functions

;; Check if a principal is an authorized manufacturer
(define-private (is-authorized-manufacturer (manufacturer principal))
    (match (map-get? authorized-manufacturers manufacturer)
        auth-info (get is-active auth-info)
        false
    )
)

;; Validate item status
(define-private (is-valid-status (status (string-ascii 20)))
    (or
        (is-eq status "new")
        (is-eq status "good")
        (is-eq status "fair")
        (is-eq status "poor")
        (is-eq status "damaged")
        (is-eq status "stolen")
        (is-eq status "lost")
    )
)

;; Helper function to remove item from list
(define-private (remove-item-id (item uint))
    (not (is-eq item (var-get next-item-id)))
)

;; Read-only functions

;; Get item details
(define-read-only (get-item-details (item-id uint))
    (map-get? fashion-items item-id)
)

;; Get ownership history for an item
(define-read-only (get-ownership-history (item-id uint) (transfer-id uint))
    (map-get? ownership-history { item-id: item-id, transfer-id: transfer-id })
)

;; Get all items owned by a principal
(define-read-only (get-owner-items (owner principal))
    (default-to (list) (map-get? owner-items owner))
)

;; Check if an item exists
(define-read-only (item-exists (item-id uint))
    (is-some (map-get? fashion-items item-id))
)

;; Get item by serial number
(define-read-only (get-item-by-serial (serial-number (string-ascii 50)))
    (map-get? serial-registry serial-number)
)

;; Get manufacturer info
(define-read-only (get-manufacturer-info (manufacturer principal))
    (map-get? authorized-manufacturers manufacturer)
)

;; Get current item ID counter
(define-read-only (get-next-item-id)
    (var-get next-item-id)
)

;; Get contract admin
(define-read-only (get-contract-admin)
    (var-get contract-admin)
)

;; Check if a principal owns a specific item
(define-read-only (is-item-owner (item-id uint) (owner principal))
    (match (map-get? fashion-items item-id)
        item (is-eq (get current-owner item) owner)
        false
    )
)

;; title: fashion-registry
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

