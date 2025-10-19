;; title: TechIncubator
;; version: 1.0.0
;; summary: Multi-signature wallet for startup incubation
;; description: A 2-of-2 multisig wallet requiring both incubator and entrepreneur approval for fund transfers

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-already-signed (err u104))
(define-constant err-already-executed (err u105))
(define-constant err-proposal-expired (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-transfer-failed (err u108))
(define-constant err-invalid-signer (err u109))
(define-constant err-wallet-not-found (err u110))
(define-constant err-wallet-exists (err u111))

;; data vars
;;
(define-data-var proposal-nonce uint u0)

;; data maps
;;

;; Wallet structure: maps wallet-id to incubator and entrepreneur principals
(define-map wallets
    uint
    {
        incubator: principal,
        entrepreneur: principal,
        created-at: uint
    }
)

;; Wallet balance tracking
(define-map wallet-balances uint uint)

;; Proposal structure
(define-map proposals
    uint
    {
        wallet-id: uint,
        recipient: principal,
        amount: uint,
        memo: (string-utf8 256),
        incubator-signed: bool,
        entrepreneur-signed: bool,
        executed: bool,
        created-at: uint,
        expires-at: uint
    }
)

;; Track wallet count
(define-data-var wallet-count uint u0)

;; public functions
;;

;; Create a new multisig wallet
(define-public (create-wallet (incubator principal) (entrepreneur principal))
    (let
        (
            (wallet-id (var-get wallet-count))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? wallets wallet-id)) err-wallet-exists)

        (map-set wallets wallet-id {
            incubator: incubator,
            entrepreneur: entrepreneur,
            created-at: block-height
        })

        (map-set wallet-balances wallet-id u0)
        (var-set wallet-count (+ wallet-id u1))
        (ok wallet-id)
    )
)

;; Deposit funds to a wallet
(define-public (deposit (wallet-id uint) (amount uint))
    (let
        (
            (wallet (unwrap! (map-get? wallets wallet-id) err-wallet-not-found))
            (current-balance (default-to u0 (map-get? wallet-balances wallet-id)))
        )
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer STX from sender to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update wallet balance
        (map-set wallet-balances wallet-id (+ current-balance amount))
        (ok true)
    )
)

;; Create a withdrawal proposal
(define-public (propose-withdrawal (wallet-id uint) (recipient principal) (amount uint) (memo (string-utf8 256)))
    (let
        (
            (wallet (unwrap! (map-get? wallets wallet-id) err-wallet-not-found))
            (current-balance (default-to u0 (map-get? wallet-balances wallet-id)))
            (proposal-id (var-get proposal-nonce))
            (is-incubator (is-eq tx-sender (get incubator wallet)))
            (is-entrepreneur (is-eq tx-sender (get entrepreneur wallet)))
        )
        (asserts! (or is-incubator is-entrepreneur) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= current-balance amount) err-insufficient-balance)

        (map-set proposals proposal-id {
            wallet-id: wallet-id,
            recipient: recipient,
            amount: amount,
            memo: memo,
            incubator-signed: is-incubator,
            entrepreneur-signed: is-entrepreneur,
            executed: false,
            created-at: block-height,
            expires-at: (+ block-height u144) ;; Expires after ~24 hours (144 blocks)
        })

        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Sign a proposal
(define-public (sign-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (wallet (unwrap! (map-get? wallets (get wallet-id proposal)) err-wallet-not-found))
            (is-incubator (is-eq tx-sender (get incubator wallet)))
            (is-entrepreneur (is-eq tx-sender (get entrepreneur wallet)))
        )
        (asserts! (or is-incubator is-entrepreneur) err-not-authorized)
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (< block-height (get expires-at proposal)) err-proposal-expired)

        ;; Check if already signed by this party
        (asserts! (not (and is-incubator (get incubator-signed proposal))) err-already-signed)
        (asserts! (not (and is-entrepreneur (get entrepreneur-signed proposal))) err-already-signed)

        ;; Update proposal with signature
        (map-set proposals proposal-id (merge proposal {
            incubator-signed: (or (get incubator-signed proposal) is-incubator),
            entrepreneur-signed: (or (get entrepreneur-signed proposal) is-entrepreneur)
        }))

        (ok true)
    )
)

;; Execute a fully signed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (wallet (unwrap! (map-get? wallets (get wallet-id proposal)) err-wallet-not-found))
            (current-balance (default-to u0 (map-get? wallet-balances (get wallet-id proposal))))
            (is-incubator (is-eq tx-sender (get incubator wallet)))
            (is-entrepreneur (is-eq tx-sender (get entrepreneur wallet)))
        )
        (asserts! (or is-incubator is-entrepreneur) err-not-authorized)
        (asserts! (get incubator-signed proposal) err-not-authorized)
        (asserts! (get entrepreneur-signed proposal) err-not-authorized)
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (< block-height (get expires-at proposal)) err-proposal-expired)
        (asserts! (>= current-balance (get amount proposal)) err-insufficient-balance)

        ;; Transfer funds from contract to recipient
        (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))

        ;; Update wallet balance
        (map-set wallet-balances (get wallet-id proposal) (- current-balance (get amount proposal)))

        ;; Mark proposal as executed
        (map-set proposals proposal-id (merge proposal { executed: true }))

        (ok true)
    )
)

;; read only functions
;;

;; Get wallet details
(define-read-only (get-wallet (wallet-id uint))
    (map-get? wallets wallet-id)
)

;; Get wallet balance
(define-read-only (get-wallet-balance (wallet-id uint))
    (ok (default-to u0 (map-get? wallet-balances wallet-id)))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Check if caller is authorized for a wallet
(define-read-only (is-authorized (wallet-id uint) (caller principal))
    (match (map-get? wallets wallet-id)
        wallet (or
            (is-eq caller (get incubator wallet))
            (is-eq caller (get entrepreneur wallet))
        )
        false
    )
)

;; Get total wallet count
(define-read-only (get-wallet-count)
    (ok (var-get wallet-count))
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-nonce))
)

;; private functions
;;
