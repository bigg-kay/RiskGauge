;; title: RiskGauge
;; version: 1.0.0
;; summary: Oracle-fed protocol for tokenizing financial risk assessment accuracy
;; description: Allows users to derive synthetic risk exposure through tokenized risk assessments

;; traits
;;

;; token definitions
(define-fungible-token risk-token)
(define-fungible-token accuracy-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-ORACLE (err u101))
(define-constant ERR-INVALID-RISK-SCORE (err u102))
(define-constant ERR-ASSESSMENT-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-RESOLVED (err u104))
(define-constant ERR-NOT-RESOLVED (err u105))
(define-constant ERR-INSUFFICIENT-BALANCE (err u106))
(define-constant ERR-INVALID-AMOUNT (err u107))
(define-constant ERR-POSITION-NOT-FOUND (err u108))
(define-constant ERR-ZERO-AMOUNT (err u109))

(define-constant MAX-RISK-SCORE u1000)
(define-constant ACCURACY-THRESHOLD u50)
(define-constant BASE-REWARD u1000000)

;; data vars
(define-data-var assessment-nonce uint u0)
(define-data-var total-assessments uint u0)
(define-data-var protocol-fee-rate uint u25) ;; 0.25% in basis points

;; data maps
(define-map oracles principal bool)

(define-map risk-assessments uint {
    assessor: principal,
    asset-id: (string-ascii 32),
    predicted-risk: uint,
    timestamp: uint,
    resolved: bool,
    actual-risk: uint,
    accuracy-score: uint
})

(define-map assessor-stats principal {
    total-assessments: uint,
    accurate-assessments: uint,
    total-accuracy-score: uint,
    risk-tokens-earned: uint
})

(define-map synthetic-positions principal {
    risk-exposure: uint,
    collateral: uint,
    entry-timestamp: uint
})

(define-map asset-risk-data (string-ascii 32) {
    current-risk: uint,
    last-updated: uint,
    oracle: principal
})

;; private functions
(define-private (is-oracle (account principal))
    (default-to false (map-get? oracles account))
)

(define-private (calculate-accuracy (predicted uint) (actual uint))
    (let (
        (diff (if (> predicted actual)
                  (- predicted actual)
                  (- actual predicted)))
        (max-diff MAX-RISK-SCORE)
    )
        (if (> diff max-diff)
            u0
            (- u100 (/ (* diff u100) max-diff))
        )
    )
)

(define-private (min-uint (a uint) (b uint))
    (if (<= a b) a b)
)

;; public functions

;; Admin functions
(define-public (add-oracle (oracle-address principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set oracles oracle-address true))
    )
)

(define-public (remove-oracle (oracle-address principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-delete oracles oracle-address))
    )
)

(define-public (set-protocol-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-fee u1000) ERR-INVALID-AMOUNT)
        (ok (var-set protocol-fee-rate new-fee))
    )
)

;; Oracle functions
(define-public (submit-asset-risk (asset-id (string-ascii 32)) (risk-score uint))
    (begin
        (asserts! (is-oracle tx-sender) ERR-NOT-ORACLE)
        (asserts! (<= risk-score MAX-RISK-SCORE) ERR-INVALID-RISK-SCORE)
        (ok (map-set asset-risk-data asset-id {
            current-risk: risk-score,
            last-updated: stacks-block-height,
            oracle: tx-sender
        }))
    )
)

(define-public (resolve-assessment (assessment-id uint) (actual-risk uint))
    (let (
        (assessment (unwrap! (map-get? risk-assessments assessment-id) ERR-ASSESSMENT-NOT-FOUND))
        (assessor (get assessor assessment))
        (predicted (get predicted-risk assessment))
    )
        (asserts! (is-oracle tx-sender) ERR-NOT-ORACLE)
        (asserts! (not (get resolved assessment)) ERR-ALREADY-RESOLVED)
        (asserts! (<= actual-risk MAX-RISK-SCORE) ERR-INVALID-RISK-SCORE)

        (let (
            (accuracy (calculate-accuracy predicted actual-risk))
            (current-stats (default-to
                { total-assessments: u0, accurate-assessments: u0, total-accuracy-score: u0, risk-tokens-earned: u0 }
                (map-get? assessor-stats assessor)))
            (is-accurate (>= accuracy ACCURACY-THRESHOLD))
            (reward-amount (if is-accurate (* BASE-REWARD accuracy) u0))
        )
            ;; Update assessment with resolution
            (map-set risk-assessments assessment-id (merge assessment {
                resolved: true,
                actual-risk: actual-risk,
                accuracy-score: accuracy
            }))

            ;; Update assessor stats
            (map-set assessor-stats assessor {
                total-assessments: (+ (get total-assessments current-stats) u1),
                accurate-assessments: (if is-accurate
                    (+ (get accurate-assessments current-stats) u1)
                    (get accurate-assessments current-stats)),
                total-accuracy-score: (+ (get total-accuracy-score current-stats) accuracy),
                risk-tokens-earned: (+ (get risk-tokens-earned current-stats) reward-amount)
            })

            ;; Mint accuracy tokens as reward
            (if (> reward-amount u0)
                (try! (ft-mint? accuracy-token reward-amount assessor))
                true
            )

            (ok accuracy)
        )
    )
)

;; User functions
(define-public (create-risk-assessment (asset-id (string-ascii 32)) (predicted-risk uint))
    (let (
        (assessment-id (var-get assessment-nonce))
    )
        (asserts! (<= predicted-risk MAX-RISK-SCORE) ERR-INVALID-RISK-SCORE)

        (map-set risk-assessments assessment-id {
            assessor: tx-sender,
            asset-id: asset-id,
            predicted-risk: predicted-risk,
            timestamp: stacks-block-height,
            resolved: false,
            actual-risk: u0,
            accuracy-score: u0
        })

        (var-set assessment-nonce (+ assessment-id u1))
        (var-set total-assessments (+ (var-get total-assessments) u1))

        ;; Mint risk tokens to assessor for participating
        (try! (ft-mint? risk-token u100 tx-sender))

        (ok assessment-id)
    )
)

(define-public (open-synthetic-position (risk-exposure uint) (collateral uint))
    (begin
        (asserts! (> risk-exposure u0) ERR-ZERO-AMOUNT)
        (asserts! (> collateral u0) ERR-ZERO-AMOUNT)
        (asserts! (>= collateral (/ risk-exposure u2)) ERR-INSUFFICIENT-BALANCE)

        ;; Lock collateral (represented by risk tokens)
        (try! (ft-burn? risk-token collateral tx-sender))

        (ok (map-set synthetic-positions tx-sender {
            risk-exposure: risk-exposure,
            collateral: collateral,
            entry-timestamp: stacks-block-height
        }))
    )
)

(define-public (close-synthetic-position)
    (let (
        (position (unwrap! (map-get? synthetic-positions tx-sender) ERR-POSITION-NOT-FOUND))
        (collateral (get collateral position))
        (exposure (get risk-exposure position))
        (duration (- stacks-block-height (get entry-timestamp position)))
        (yield-amount (/ (* exposure duration) u10000))
        (return-amount (+ collateral yield-amount))
    )
        ;; Return collateral plus yield
        (try! (ft-mint? risk-token return-amount tx-sender))

        ;; Delete position
        (map-delete synthetic-positions tx-sender)

        (ok return-amount)
    )
)

(define-public (transfer-risk-tokens (amount uint) (recipient principal))
    (begin
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (try! (ft-transfer? risk-token amount tx-sender recipient))
        (ok true)
    )
)

(define-public (transfer-accuracy-tokens (amount uint) (recipient principal))
    (begin
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (try! (ft-transfer? accuracy-token amount tx-sender recipient))
        (ok true)
    )
)

;; Redeem accuracy tokens for risk tokens
(define-public (redeem-accuracy-tokens (amount uint))
    (let (
        (risk-amount (* amount u10))
    )
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (try! (ft-burn? accuracy-token amount tx-sender))
        (try! (ft-mint? risk-token risk-amount tx-sender))
        (ok risk-amount)
    )
)

;; read only functions
(define-read-only (get-assessment (assessment-id uint))
    (map-get? risk-assessments assessment-id)
)

(define-read-only (get-assessor-stats (assessor principal))
    (map-get? assessor-stats assessor)
)

(define-read-only (get-asset-risk (asset-id (string-ascii 32)))
    (map-get? asset-risk-data asset-id)
)

(define-read-only (get-synthetic-position (user principal))
    (map-get? synthetic-positions user)
)

(define-read-only (get-total-assessments)
    (var-get total-assessments)
)

(define-read-only (get-risk-token-balance (account principal))
    (ft-get-balance risk-token account)
)

(define-read-only (get-accuracy-token-balance (account principal))
    (ft-get-balance accuracy-token account)
)

(define-read-only (is-oracle-registered (account principal))
    (is-oracle account)
)

(define-read-only (get-protocol-fee)
    (var-get protocol-fee-rate)
)

(define-read-only (calculate-position-value (user principal))
    (match (map-get? synthetic-positions user)
        position
            (let (
                (collateral (get collateral position))
                (exposure (get risk-exposure position))
                (duration (- stacks-block-height (get entry-timestamp position)))
                (yield-amount (/ (* exposure duration) u10000))
            )
                (ok (+ collateral yield-amount))
            )
        ERR-POSITION-NOT-FOUND
    )
)
