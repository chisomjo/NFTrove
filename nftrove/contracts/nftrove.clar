;; Define SIP-009 NFT Trait
(define-trait nft-standard-trait
    (
        ;; Transfer token to a specified principal
        (transfer (uint principal principal) (response bool uint))

        ;; Get the owner of the specified token ID
        (get-owner (uint) (response (optional principal) uint))

        ;; Get the last token ID
        (get-last-token-id () (response uint uint))

        ;; Get the token URI
        (get-token-uri (uint) (response (optional (string-utf8 256)) uint))
    )
)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-not-found (err u102))
(define-constant err-listing-not-found (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-invalid-price (err u105))
(define-constant err-marketplace-paused (err u106))

;; Data Variables
(define-data-var last-token-id uint u0)
(define-data-var marketplace-paused bool false)
(define-data-var marketplace-fee-rate uint u250) ;; 2.5% fee (basis points)

;; Define the NFT
(define-non-fungible-token marketplace-token uint)

;; Data Maps
(define-map token-metadata 
    uint 
    {
        current-owner: principal,
        metadata-uri: (string-utf8 256),
        minter: principal
    }
)

(define-map token-listings 
    uint 
    {
        price: uint,
        seller: principal,
        expiration-height: uint
    }
)

;; Private Functions
(define-private (is-current-owner (token-id uint))
    (match (map-get? token-metadata token-id)
        token-info (is-eq tx-sender (get current-owner token-info))
        false
    )    
)

(define-private (transfer-token (token-id uint) (from principal) (to principal))
    (let (
        (token-data (map-get? token-metadata token-id))
    )
        (asserts! (is-some token-data) err-token-not-found)
        (try! (nft-transfer? marketplace-token token-id from to))
        (map-set token-metadata token-id 
            (merge (unwrap-panic token-data)
                   {current-owner: to}))
        (ok true)
    )
)

(define-private (calculate-marketplace-fee (price uint))
    (/ (* price (var-get marketplace-fee-rate)) u10000)
)

;; Public Functions

;; SIP009: Transfer token
(define-public (transfer (token-id uint) (from principal) (to principal))
    (begin
        (asserts! (not (var-get marketplace-paused)) err-marketplace-paused)
        (asserts! (is-eq tx-sender from) err-not-token-owner)
        (asserts! (is-current-owner token-id) err-not-token-owner)
        ;; Ensure the recipient is not the contract owner (optional safety check)
        (asserts! (not (is-eq to contract-owner)) (err u999)) ;; Custom error for invalid recipient
        (transfer-token token-id from to)
    )
)

;; NFT Core Functions
(define-public (mint-token (metadata-uri (string-utf8 256)))
    (let
        ((token-id (+ (var-get last-token-id) u1)))
        (asserts! (not (var-get marketplace-paused)) err-marketplace-paused)
        ;; Ensure metadata-url is not empty
        (asserts! (> (len metadata-uri) u0) (err u998)) ;; Add custom error for empty metadata-url
        (try! (nft-mint? marketplace-token token-id tx-sender))
        (map-set token-metadata token-id 
            {
                current-owner: tx-sender,
                metadata-uri: metadata-uri,
                minter: tx-sender
            })
        (var-set last-token-id token-id)
        (ok token-id))
)

;; Marketplace Functions
(define-public (list-token (token-id uint) (price uint) (expiration-height uint))
    (begin
        (asserts! (not (var-get marketplace-paused)) err-marketplace-paused)
        (asserts! (> price u0) err-invalid-price)
        (asserts! (is-current-owner token-id) err-not-token-owner)
        ;; Ensure expiry is a future block height
        (asserts! (> expiration-height u0) (err u997)) ;; Add custom error for invalid expiry
        (map-set token-listings token-id 
            {
                price: price,
                seller: tx-sender,
                expiration-height: (+ block-height expiration-height)
            })
        (ok true))
)

(define-public (unlist-token (token-id uint))
    (begin
        (asserts! (not (var-get marketplace-paused)) err-marketplace-paused)
        (asserts! (is-current-owner token-id) err-not-token-owner)
        (map-delete token-listings token-id)
        (ok true))
)

(define-public (purchase-token (token-id uint))
    (let
        (
            (listing (unwrap! (map-get? token-listings token-id) err-listing-not-found))
            (price (get price listing))
            (seller (get seller listing))
            (expiration-height (get expiration-height listing))
        )
        (asserts! (not (var-get marketplace-paused)) err-marketplace-paused)
        (asserts! (<= block-height expiration-height) err-listing-not-found)
        (asserts! (>= (stx-get-balance tx-sender) price) err-insufficient-funds)
        (let
            (
                (marketplace-fee (calculate-marketplace-fee price))
                (seller-proceeds (- price marketplace-fee))
            )
            (try! (stx-transfer? seller-proceeds tx-sender seller))
            (try! (stx-transfer? marketplace-fee tx-sender contract-owner))
            (try! (transfer-token token-id seller tx-sender))
            (map-delete token-listings token-id)
            (ok true)))
)

;; Read-only Functions
(define-read-only (get-token-metadata (token-id uint))
    (map-get? token-metadata token-id)
)

(define-read-only (get-token-listing (token-id uint))
    (map-get? token-listings token-id)
)

;; SIP009: Get the owner of the specified token ID
(define-read-only (get-owner (token-id uint))
    (match (map-get? token-metadata token-id)
        token-data (ok (some (get current-owner token-data)))
        (ok none)
    )
)

;; SIP009: Get the last token ID
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

;; SIP009: Get the token URI
(define-read-only (get-token-uri (token-id uint))
    (match (map-get? token-metadata token-id)
        token-data (ok (some (get metadata-uri token-data)))
        (ok none)
    )
)

;; Admin Functions
(define-public (set-marketplace-fee-rate (new-fee-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee-rate u1000) err-invalid-price) ;; Max 10% fee
        (var-set marketplace-fee-rate new-fee-rate)
        (ok true))
)

(define-public (toggle-marketplace-pause)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set marketplace-paused (not (var-get marketplace-paused)))
        (ok true))
)

(define-public (update-listing-expiration (token-id uint) (new-expiration uint))
    (let
        ((listing (unwrap! (map-get? token-listings token-id) err-listing-not-found)))
        (asserts! (is-eq tx-sender (get seller listing)) err-not-token-owner)
        (map-set token-listings token-id 
            (merge listing {expiration-height: (+ block-height new-expiration)}))
        (ok true))
)