;; title: GlowProof
;; version: 1.0.0
;; summary: Tokenizes cosmetic ingredient lists and testing data for on-chain verification
;; description: A protocol that secures on-chain verification of cosmetic product claims,
;;              including ingredient lists, testing data, and certifications.

;; traits
;;

;; token definitions
;; NFT for product certifications
(define-non-fungible-token product-certificate uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-not-verified (err u105))
(define-constant err-already-verified (err u106))

;; data vars
(define-data-var product-counter uint u0)
(define-data-var verifier-counter uint u0)

;; data maps

;; Product registry - stores cosmetic product information
(define-map products
    uint
    {
        owner: principal,
        name: (string-ascii 100),
        brand: (string-ascii 100),
        ingredient-hash: (buff 32),
        created-at: uint,
        is-verified: bool,
        verified-by: (optional principal)
    }
)

;; Ingredient lists - detailed ingredient data for each product
(define-map ingredient-lists
    uint
    {
        ingredients: (string-utf8 2000),
        concentration-data: (string-utf8 500),
        allergens: (string-utf8 500)
    }
)

;; Testing data for products
(define-map testing-data
    uint
    {
        test-type: (string-ascii 100),
        test-date: uint,
        lab-name: (string-ascii 100),
        result-hash: (buff 32),
        passed: bool,
        notes: (string-utf8 500)
    }
)

;; Authorized verifiers (labs, certifying bodies)
(define-map verifiers
    principal
    {
        name: (string-ascii 100),
        certification-type: (string-ascii 50),
        is-active: bool,
        verified-count: uint
    }
)

;; Product claims (e.g., "organic", "cruelty-free", "vegan")
(define-map product-claims
    { product-id: uint, claim-id: uint }
    {
        claim-type: (string-ascii 50),
        description: (string-utf8 500),
        evidence-hash: (buff 32),
        verified: bool,
        verified-by: (optional principal)
    }
)

;; Track number of claims per product
(define-map product-claim-count uint uint)

;; public functions

;; Register a new cosmetic product
(define-public (register-product
    (name (string-ascii 100))
    (brand (string-ascii 100))
    (ingredient-hash (buff 32)))
    (let
        (
            (product-id (+ (var-get product-counter) u1))
        )
        (asserts! (> (len name) u0) err-invalid-input)
        (asserts! (> (len brand) u0) err-invalid-input)

        (map-set products product-id
            {
                owner: tx-sender,
                name: name,
                brand: brand,
                ingredient-hash: ingredient-hash,
                created-at: stacks-block-height,
                is-verified: false,
                verified-by: none
            }
        )

        (var-set product-counter product-id)
        (ok product-id)
    )
)

;; Add detailed ingredient list to a product
(define-public (add-ingredient-list
    (product-id uint)
    (ingredients (string-utf8 2000))
    (concentration-data (string-utf8 500))
    (allergens (string-utf8 500)))
    (let
        (
            (product (unwrap! (map-get? products product-id) err-not-found))
        )
        (asserts! (is-eq (get owner product) tx-sender) err-unauthorized)

        (map-set ingredient-lists product-id
            {
                ingredients: ingredients,
                concentration-data: concentration-data,
                allergens: allergens
            }
        )
        (ok true)
    )
)

;; Add testing data for a product
(define-public (add-testing-data
    (product-id uint)
    (test-type (string-ascii 100))
    (test-date uint)
    (lab-name (string-ascii 100))
    (result-hash (buff 32))
    (passed bool)
    (notes (string-utf8 500)))
    (let
        (
            (product (unwrap! (map-get? products product-id) err-not-found))
        )
        (asserts! (is-eq (get owner product) tx-sender) err-unauthorized)

        (map-set testing-data product-id
            {
                test-type: test-type,
                test-date: test-date,
                lab-name: lab-name,
                result-hash: result-hash,
                passed: passed,
                notes: notes
            }
        )
        (ok true)
    )
)

;; Register as a verifier (admin only)
(define-public (register-verifier
    (verifier-address principal)
    (name (string-ascii 100))
    (certification-type (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? verifiers verifier-address)) err-already-exists)

        (map-set verifiers verifier-address
            {
                name: name,
                certification-type: certification-type,
                is-active: true,
                verified-count: u0
            }
        )
        (ok true)
    )
)

;; Verify a product (verifier only)
(define-public (verify-product (product-id uint))
    (let
        (
            (product (unwrap! (map-get? products product-id) err-not-found))
            (verifier (unwrap! (map-get? verifiers tx-sender) err-unauthorized))
        )
        (asserts! (get is-active verifier) err-unauthorized)
        (asserts! (not (get is-verified product)) err-already-verified)

        ;; Update product verification status
        (map-set products product-id
            (merge product {
                is-verified: true,
                verified-by: (some tx-sender)
            })
        )

        ;; Update verifier stats
        (map-set verifiers tx-sender
            (merge verifier {
                verified-count: (+ (get verified-count verifier) u1)
            })
        )

        ;; Mint certificate NFT to product owner
        (try! (nft-mint? product-certificate product-id (get owner product)))

        (ok true)
    )
)

;; Add a claim to a product
(define-public (add-product-claim
    (product-id uint)
    (claim-type (string-ascii 50))
    (description (string-utf8 500))
    (evidence-hash (buff 32)))
    (let
        (
            (product (unwrap! (map-get? products product-id) err-not-found))
            (current-count (default-to u0 (map-get? product-claim-count product-id)))
            (claim-id (+ current-count u1))
        )
        (asserts! (is-eq (get owner product) tx-sender) err-unauthorized)

        (map-set product-claims
            { product-id: product-id, claim-id: claim-id }
            {
                claim-type: claim-type,
                description: description,
                evidence-hash: evidence-hash,
                verified: false,
                verified-by: none
            }
        )

        (map-set product-claim-count product-id claim-id)
        (ok claim-id)
    )
)

;; Verify a specific claim (verifier only)
(define-public (verify-claim (product-id uint) (claim-id uint))
    (let
        (
            (claim (unwrap! (map-get? product-claims { product-id: product-id, claim-id: claim-id }) err-not-found))
            (verifier (unwrap! (map-get? verifiers tx-sender) err-unauthorized))
        )
        (asserts! (get is-active verifier) err-unauthorized)
        (asserts! (not (get verified claim)) err-already-verified)

        (map-set product-claims
            { product-id: product-id, claim-id: claim-id }
            (merge claim {
                verified: true,
                verified-by: (some tx-sender)
            })
        )
        (ok true)
    )
)

;; Deactivate a verifier (admin only)
(define-public (deactivate-verifier (verifier-address principal))
    (let
        (
            (verifier (unwrap! (map-get? verifiers verifier-address) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set verifiers verifier-address
            (merge verifier { is-active: false })
        )
        (ok true)
    )
)

;; Transfer product ownership
(define-public (transfer-product (product-id uint) (new-owner principal))
    (let
        (
            (product (unwrap! (map-get? products product-id) err-not-found))
        )
        (asserts! (is-eq (get owner product) tx-sender) err-unauthorized)

        (map-set products product-id
            (merge product { owner: new-owner })
        )

        ;; Transfer certificate if exists
        (match (nft-get-owner? product-certificate product-id)
            owner (try! (nft-transfer? product-certificate product-id tx-sender new-owner))
            true
        )
        (ok true)
    )
)

;; read only functions

;; Get product details
(define-read-only (get-product (product-id uint))
    (map-get? products product-id)
)

;; Get ingredient list for a product
(define-read-only (get-ingredient-list (product-id uint))
    (map-get? ingredient-lists product-id)
)

;; Get testing data for a product
(define-read-only (get-testing-data (product-id uint))
    (map-get? testing-data product-id)
)

;; Get verifier information
(define-read-only (get-verifier (verifier-address principal))
    (map-get? verifiers verifier-address)
)

;; Get product claim
(define-read-only (get-product-claim (product-id uint) (claim-id uint))
    (map-get? product-claims { product-id: product-id, claim-id: claim-id })
)

;; Get total claims for a product
(define-read-only (get-product-claim-count (product-id uint))
    (default-to u0 (map-get? product-claim-count product-id))
)

;; Check if product is verified
(define-read-only (is-product-verified (product-id uint))
    (match (map-get? products product-id)
        product (ok (get is-verified product))
        err-not-found
    )
)

;; Get total registered products
(define-read-only (get-total-products)
    (var-get product-counter)
)

;; Get certificate owner
(define-read-only (get-certificate-owner (product-id uint))
    (nft-get-owner? product-certificate product-id)
)

;; Check if address is an active verifier
(define-read-only (is-active-verifier (address principal))
    (match (map-get? verifiers address)
        verifier (get is-active verifier)
        false
    )
)

;; private functions
;;
