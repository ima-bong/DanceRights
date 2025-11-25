;; title: DanceRights
;; version: 1.0.0
;; summary: Registry for tokenizing dance choreography ownership and managing decentralized performance rights
;; description: This contract allows choreographers to register their dance works as NFTs,
;; manage ownership rights, and handle performance licensing with royalty distributions.

;; ===================================
;; Constants
;; ===================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-PRICE (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-LICENSE-EXPIRED (err u105))
(define-constant ERR-INVALID-DURATION (err u106))
(define-constant ERR-TRANSFER-FAILED (err u107))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Royalty percentage (in basis points, e.g., 500 = 5%)
(define-constant DEFAULT-ROYALTY-BPS u500)

;; ===================================
;; Data Variables
;; ===================================

;; Counter for choreography IDs
(define-data-var choreography-id-nonce uint u0)

;; Counter for license IDs
(define-data-var license-id-nonce uint u0)

;; Platform fee percentage (in basis points)
(define-data-var platform-fee-bps uint u250) ;; 2.5%

;; ===================================
;; Data Maps
;; ===================================

;; Choreography registry
(define-map choreographies
    { choreography-id: uint }
    {
        owner: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        ipfs-hash: (string-ascii 64),
        creation-date: uint,
        royalty-percentage: uint,
        is-for-sale: bool,
        sale-price: uint
    }
)

;; Performance licenses
(define-map performance-licenses
    { license-id: uint }
    {
        choreography-id: uint,
        licensee: principal,
        start-block: uint,
        end-block: uint,
        license-fee: uint,
        is-active: bool
    }
)

;; Track licenses by choreography for enumeration
(define-map choreography-licenses
    { choreography-id: uint, license-id: uint }
    { exists: bool }
)

;; Track choreographies owned by a principal
(define-map owner-choreographies
    { owner: principal, choreography-id: uint }
    { exists: bool }
)

;; Royalty earnings tracking
(define-map royalty-earnings
    { owner: principal }
    { total-earned: uint }
)

;; ===================================
;; Private Functions
;; ===================================

;; Calculate platform fee
(define-private (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-bps)) u10000)
)

;; Calculate royalty amount
(define-private (calculate-royalty (amount uint) (royalty-bps uint))
    (/ (* amount royalty-bps) u10000)
)

;; ===================================
;; Public Functions - Choreography Management
;; ===================================

;; Register a new dance choreography
(define-public (register-choreography
    (title (string-ascii 100))
    (description (string-utf8 500))
    (ipfs-hash (string-ascii 64))
    (royalty-percentage uint))
    (let
        (
            (new-id (+ (var-get choreography-id-nonce) u1))
        )
        ;; Validate royalty percentage (max 50%)
        (asserts! (<= royalty-percentage u5000) ERR-INVALID-PRICE)

        ;; Store choreography data
        (map-set choreographies
            { choreography-id: new-id }
            {
                owner: tx-sender,
                title: title,
                description: description,
                ipfs-hash: ipfs-hash,
                creation-date: stacks-block-height,
                royalty-percentage: royalty-percentage,
                is-for-sale: false,
                sale-price: u0
            }
        )

        ;; Track ownership
        (map-set owner-choreographies
            { owner: tx-sender, choreography-id: new-id }
            { exists: true }
        )

        ;; Increment nonce
        (var-set choreography-id-nonce new-id)

        (ok new-id)
    )
)

;; Update choreography metadata (owner only)
(define-public (update-choreography
    (choreography-id uint)
    (title (string-ascii 100))
    (description (string-utf8 500))
    (ipfs-hash (string-ascii 64)))
    (let
        (
            (choreography (unwrap! (map-get? choreographies { choreography-id: choreography-id }) ERR-NOT-FOUND))
        )
        ;; Check authorization
        (asserts! (is-eq tx-sender (get owner choreography)) ERR-NOT-AUTHORIZED)

        ;; Update metadata
        (map-set choreographies
            { choreography-id: choreography-id }
            (merge choreography {
                title: title,
                description: description,
                ipfs-hash: ipfs-hash
            })
        )

        (ok true)
    )
)

;; List choreography for sale
(define-public (list-for-sale (choreography-id uint) (price uint))
    (let
        (
            (choreography (unwrap! (map-get? choreographies { choreography-id: choreography-id }) ERR-NOT-FOUND))
        )
        ;; Check authorization
        (asserts! (is-eq tx-sender (get owner choreography)) ERR-NOT-AUTHORIZED)

        ;; Validate price
        (asserts! (> price u0) ERR-INVALID-PRICE)

        ;; Update listing status
        (map-set choreographies
            { choreography-id: choreography-id }
            (merge choreography {
                is-for-sale: true,
                sale-price: price
            })
        )

        (ok true)
    )
)

;; Remove choreography from sale
(define-public (unlist-from-sale (choreography-id uint))
    (let
        (
            (choreography (unwrap! (map-get? choreographies { choreography-id: choreography-id }) ERR-NOT-FOUND))
        )
        ;; Check authorization
        (asserts! (is-eq tx-sender (get owner choreography)) ERR-NOT-AUTHORIZED)

        ;; Update listing status
        (map-set choreographies
            { choreography-id: choreography-id }
            (merge choreography {
                is-for-sale: false,
                sale-price: u0
            })
        )

        (ok true)
    )
)

;; Purchase choreography ownership
(define-public (purchase-choreography (choreography-id uint))
    (let
        (
            (choreography (unwrap! (map-get? choreographies { choreography-id: choreography-id }) ERR-NOT-FOUND))
            (seller (get owner choreography))
            (price (get sale-price choreography))
            (platform-fee (calculate-platform-fee price))
            (seller-amount (- price platform-fee))
        )
        ;; Check if for sale
        (asserts! (get is-for-sale choreography) ERR-NOT-AUTHORIZED)

        ;; Check buyer is not seller
        (asserts! (not (is-eq tx-sender seller)) ERR-NOT-AUTHORIZED)

        ;; Transfer payment to seller
        (unwrap! (stx-transfer? seller-amount tx-sender seller) ERR-TRANSFER-FAILED)

        ;; Transfer platform fee to contract owner
        (unwrap! (stx-transfer? platform-fee tx-sender CONTRACT-OWNER) ERR-TRANSFER-FAILED)

        ;; Remove from previous owner's registry
        (map-delete owner-choreographies { owner: seller, choreography-id: choreography-id })

        ;; Add to new owner's registry
        (map-set owner-choreographies
            { owner: tx-sender, choreography-id: choreography-id }
            { exists: true }
        )

        ;; Update ownership and remove from sale
        (map-set choreographies
            { choreography-id: choreography-id }
            (merge choreography {
                owner: tx-sender,
                is-for-sale: false,
                sale-price: u0
            })
        )

        (ok true)
    )
)

;; ===================================
;; Public Functions - License Management
;; ===================================

;; Purchase a performance license
(define-public (purchase-license
    (choreography-id uint)
    (duration-blocks uint))
    (let
        (
            (choreography (unwrap! (map-get? choreographies { choreography-id: choreography-id }) ERR-NOT-FOUND))
            (owner (get owner choreography))
            (new-license-id (+ (var-get license-id-nonce) u1))
            ;; Base license fee: 0.1 STX per 1000 blocks (~1 week)
            (base-fee u100000) ;; 0.1 STX in microstacks
            (license-fee (/ (* base-fee duration-blocks) u1000))
            (platform-fee (calculate-platform-fee license-fee))
            (royalty (calculate-royalty license-fee (get royalty-percentage choreography)))
            (owner-amount (- (- license-fee platform-fee) royalty))
        )
        ;; Validate duration
        (asserts! (> duration-blocks u0) ERR-INVALID-DURATION)

        ;; Check not licensing own choreography
        (asserts! (not (is-eq tx-sender owner)) ERR-NOT-AUTHORIZED)

        ;; Transfer license fee to choreography owner
        (unwrap! (stx-transfer? owner-amount tx-sender owner) ERR-TRANSFER-FAILED)

        ;; Transfer platform fee
        (unwrap! (stx-transfer? platform-fee tx-sender CONTRACT-OWNER) ERR-TRANSFER-FAILED)

        ;; Transfer royalty to owner
        (unwrap! (stx-transfer? royalty tx-sender owner) ERR-TRANSFER-FAILED)

        ;; Update royalty earnings
        (match (map-get? royalty-earnings { owner: owner })
            existing-earnings (map-set royalty-earnings
                { owner: owner }
                { total-earned: (+ (get total-earned existing-earnings) royalty) }
            )
            (map-set royalty-earnings
                { owner: owner }
                { total-earned: royalty }
            )
        )

        ;; Create license
        (map-set performance-licenses
            { license-id: new-license-id }
            {
                choreography-id: choreography-id,
                licensee: tx-sender,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height duration-blocks),
                license-fee: license-fee,
                is-active: true
            }
        )

        ;; Track license for choreography
        (map-set choreography-licenses
            { choreography-id: choreography-id, license-id: new-license-id }
            { exists: true }
        )

        ;; Increment license nonce
        (var-set license-id-nonce new-license-id)

        (ok new-license-id)
    )
)

;; Revoke a license (owner only)
(define-public (revoke-license (license-id uint))
    (let
        (
            (license (unwrap! (map-get? performance-licenses { license-id: license-id }) ERR-NOT-FOUND))
            (choreography (unwrap! (map-get? choreographies { choreography-id: (get choreography-id license) }) ERR-NOT-FOUND))
        )
        ;; Check authorization (only choreography owner can revoke)
        (asserts! (is-eq tx-sender (get owner choreography)) ERR-NOT-AUTHORIZED)

        ;; Deactivate license
        (map-set performance-licenses
            { license-id: license-id }
            (merge license { is-active: false })
        )

        (ok true)
    )
)

;; ===================================
;; Read-Only Functions
;; ===================================

;; Get choreography details
(define-read-only (get-choreography (choreography-id uint))
    (map-get? choreographies { choreography-id: choreography-id })
)

;; Get license details
(define-read-only (get-license (license-id uint))
    (map-get? performance-licenses { license-id: license-id })
)

;; Check if license is valid
(define-read-only (is-license-valid (license-id uint))
    (match (map-get? performance-licenses { license-id: license-id })
        license (ok (and
            (get is-active license)
            (< stacks-block-height (get end-block license))
        ))
        ERR-NOT-FOUND
    )
)

;; Check if principal owns choreography
(define-read-only (owns-choreography (owner principal) (choreography-id uint))
    (default-to false (get exists (map-get? owner-choreographies { owner: owner, choreography-id: choreography-id })))
)

;; Get royalty earnings for a principal
(define-read-only (get-royalty-earnings (owner principal))
    (default-to u0 (get total-earned (map-get? royalty-earnings { owner: owner })))
)

;; Get total choreographies registered
(define-read-only (get-total-choreographies)
    (ok (var-get choreography-id-nonce))
)

;; Get total licenses issued
(define-read-only (get-total-licenses)
    (ok (var-get license-id-nonce))
)

;; Get current platform fee
(define-read-only (get-platform-fee-bps)
    (ok (var-get platform-fee-bps))
)

;; ===================================
;; Admin Functions
;; ===================================

;; Update platform fee (contract owner only)
(define-public (set-platform-fee (new-fee-bps uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-fee-bps u1000) ERR-INVALID-PRICE) ;; Max 10%
        (var-set platform-fee-bps new-fee-bps)
        (ok true)
    )
)
