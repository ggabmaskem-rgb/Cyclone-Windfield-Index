;; Gust Exceedance Payouts Contract
;; Tiered payouts based on peak 3-sec gust thresholds
;; This contract manages payout tiers and processes claims based on wind speed exceedance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-authorized (err u301))
(define-constant err-invalid-tier (err u302))
(define-constant err-claim-not-found (err u303))
(define-constant err-claim-already-processed (err u304))
(define-constant err-insufficient-funds (err u305))
(define-constant err-invalid-amount (err u306))
(define-constant err-threshold-not-met (err u307))
(define-constant err-policy-not-found (err u308))
(define-constant err-policy-expired (err u309))

;; Data Variables
(define-data-var claim-counter uint u0)
(define-data-var policy-counter uint u0)
(define-data-var total-pool-balance uint u0)
(define-data-var total-payouts-distributed uint u0)

;; Payout tier thresholds (in knots)
(define-data-var tier1-threshold uint u65)  ;; Tropical Storm
(define-data-var tier2-threshold uint u96)  ;; Category 1 Hurricane
(define-data-var tier3-threshold uint u111) ;; Category 3 Hurricane
(define-data-var tier4-threshold uint u130) ;; Category 4 Hurricane
(define-data-var tier5-threshold uint u157) ;; Category 5 Hurricane

;; Payout percentages (basis points, 10000 = 100%)
(define-data-var tier1-payout-pct uint u1000)  ;; 10%
(define-data-var tier2-payout-pct uint u2500)  ;; 25%
(define-data-var tier3-payout-pct uint u5000)  ;; 50%
(define-data-var tier4-payout-pct uint u7500)  ;; 75%
(define-data-var tier5-payout-pct uint u10000) ;; 100%

;; Data Maps

;; Store parametric insurance policies
(define-map policies
  { policy-id: uint }
  {
    policy-holder: principal,
    asset-id: uint,
    coverage-amount: uint,
    premium-paid: uint,
    policy-start: uint,
    policy-end: uint,
    is-active: bool,
    created-at: uint
  }
)

;; Store claims
(define-map claims
  { claim-id: uint }
  {
    policy-id: uint,
    claimant: principal,
    cyclone-id: uint,
    gust-speed: uint,
    payout-tier: uint,
    payout-amount: uint,
    is-processed: bool,
    claim-timestamp: uint,
    processed-timestamp: uint
  }
)

;; Track policy-to-claims relationship
(define-map policy-claims
  { policy-id: uint, cyclone-id: uint }
  { claim-id: uint, has-claimed: bool }
)

;; Store payout history
(define-map payout-history
  { payout-id: uint }
  {
    claim-id: uint,
    recipient: principal,
    amount: uint,
    timestamp: uint
  }
)

;; Policy Management Functions

(define-public (create-policy
  (asset-id uint)
  (coverage-amount uint)
  (premium-amount uint)
  (duration uint)
)
  (let
    (
      (policy-id (+ (var-get policy-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (> coverage-amount u0) err-invalid-amount)
    (asserts! (> premium-amount u0) err-invalid-amount)
    (asserts! (> duration u0) err-invalid-amount)
    
    ;; Transfer premium to contract
    (try! (stx-transfer? premium-amount tx-sender (as-contract tx-sender)))
    
    (map-set policies
      { policy-id: policy-id }
      {
        policy-holder: tx-sender,
        asset-id: asset-id,
        coverage-amount: coverage-amount,
        premium-paid: premium-amount,
        policy-start: current-block,
        policy-end: (+ current-block duration),
        is-active: true,
        created-at: current-block
      }
    )
    
    (var-set policy-counter policy-id)
    (var-set total-pool-balance (+ (var-get total-pool-balance) premium-amount))
    (ok policy-id)
  )
)

(define-public (cancel-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) err-policy-not-found))
    )
    (asserts! (is-eq tx-sender (get policy-holder policy)) err-not-authorized)
    (asserts! (get is-active policy) err-policy-not-found)
    
    (ok (map-set policies
      { policy-id: policy-id }
      (merge policy { is-active: false })
    ))
  )
)

;; Claim Processing Functions

(define-public (file-claim
  (policy-id uint)
  (cyclone-id uint)
  (gust-speed uint)
)
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) err-policy-not-found))
      (claim-id (+ (var-get claim-counter) u1))
      (payout-tier (calculate-payout-tier gust-speed))
      (payout-amount (calculate-payout-amount (get coverage-amount policy) payout-tier))
    )
    (asserts! (is-eq tx-sender (get policy-holder policy)) err-not-authorized)
    (asserts! (get is-active policy) err-policy-expired)
    (asserts! (and (>= stacks-block-height (get policy-start policy)) (<= stacks-block-height (get policy-end policy))) err-policy-expired)
    (asserts! (> payout-tier u0) err-threshold-not-met)
    (asserts! (is-none (map-get? policy-claims { policy-id: policy-id, cyclone-id: cyclone-id })) err-claim-already-processed)
    
    (map-set claims
      { claim-id: claim-id }
      {
        policy-id: policy-id,
        claimant: tx-sender,
        cyclone-id: cyclone-id,
        gust-speed: gust-speed,
        payout-tier: payout-tier,
        payout-amount: payout-amount,
        is-processed: false,
        claim-timestamp: stacks-block-height,
        processed-timestamp: u0
      }
    )
    
    (map-set policy-claims
      { policy-id: policy-id, cyclone-id: cyclone-id }
      { claim-id: claim-id, has-claimed: true }
    )
    
    (var-set claim-counter claim-id)
    (ok claim-id)
  )
)

(define-public (process-claim (claim-id uint))
  (let
    (
      (claim (unwrap! (map-get? claims { claim-id: claim-id }) err-claim-not-found))
      (policy (unwrap! (map-get? policies { policy-id: (get policy-id claim) }) err-policy-not-found))
      (payout-amount (get payout-amount claim))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get claimant claim))) err-not-authorized)
    (asserts! (not (get is-processed claim)) err-claim-already-processed)
    (asserts! (>= (var-get total-pool-balance) payout-amount) err-insufficient-funds)
    
    ;; Transfer payout
    (try! (as-contract (stx-transfer? payout-amount tx-sender (get claimant claim))))
    
    ;; Update claim status
    (map-set claims
      { claim-id: claim-id }
      (merge claim {
        is-processed: true,
        processed-timestamp: stacks-block-height
      })
    )
    
    ;; Update balances
    (var-set total-pool-balance (- (var-get total-pool-balance) payout-amount))
    (var-set total-payouts-distributed (+ (var-get total-payouts-distributed) payout-amount))
    
    (ok payout-amount)
  )
)

;; Helper Functions

(define-read-only (calculate-payout-tier (gust-speed uint))
  (if (>= gust-speed (var-get tier5-threshold))
    u5
    (if (>= gust-speed (var-get tier4-threshold))
      u4
      (if (>= gust-speed (var-get tier3-threshold))
        u3
        (if (>= gust-speed (var-get tier2-threshold))
          u2
          (if (>= gust-speed (var-get tier1-threshold))
            u1
            u0
          )
        )
      )
    )
  )
)

(define-read-only (calculate-payout-amount (coverage-amount uint) (tier uint))
  (let
    (
      (payout-pct (get-tier-payout-percentage tier))
    )
    (/ (* coverage-amount payout-pct) u10000)
  )
)

(define-read-only (get-tier-payout-percentage (tier uint))
  (if (is-eq tier u5)
    (var-get tier5-payout-pct)
    (if (is-eq tier u4)
      (var-get tier4-payout-pct)
      (if (is-eq tier u3)
        (var-get tier3-payout-pct)
        (if (is-eq tier u2)
          (var-get tier2-payout-pct)
          (if (is-eq tier u1)
            (var-get tier1-payout-pct)
            u0
          )
        )
      )
    )
  )
)

;; Administrative Functions

(define-public (update-tier-threshold (tier uint) (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= tier u1) (<= tier u5)) err-invalid-tier)
    (asserts! (> new-threshold u0) err-invalid-amount)
    
    (if (is-eq tier u1)
      (ok (var-set tier1-threshold new-threshold))
      (if (is-eq tier u2)
        (ok (var-set tier2-threshold new-threshold))
        (if (is-eq tier u3)
          (ok (var-set tier3-threshold new-threshold))
          (if (is-eq tier u4)
            (ok (var-set tier4-threshold new-threshold))
            (ok (var-set tier5-threshold new-threshold))
          )
        )
      )
    )
  )
)

(define-public (update-tier-payout (tier uint) (new-payout-pct uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= tier u1) (<= tier u5)) err-invalid-tier)
    (asserts! (<= new-payout-pct u10000) err-invalid-amount)
    
    (if (is-eq tier u1)
      (ok (var-set tier1-payout-pct new-payout-pct))
      (if (is-eq tier u2)
        (ok (var-set tier2-payout-pct new-payout-pct))
        (if (is-eq tier u3)
          (ok (var-set tier3-payout-pct new-payout-pct))
          (if (is-eq tier u4)
            (ok (var-set tier4-payout-pct new-payout-pct))
            (ok (var-set tier5-payout-pct new-payout-pct))
          )
        )
      )
    )
  )
)

;; Read-only Functions

(define-read-only (get-policy-info (policy-id uint))
  (map-get? policies { policy-id: policy-id })
)

(define-read-only (get-claim-info (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

(define-read-only (get-policy-claim (policy-id uint) (cyclone-id uint))
  (map-get? policy-claims { policy-id: policy-id, cyclone-id: cyclone-id })
)

(define-read-only (get-tier-threshold (tier uint))
  (if (is-eq tier u1)
    (var-get tier1-threshold)
    (if (is-eq tier u2)
      (var-get tier2-threshold)
      (if (is-eq tier u3)
        (var-get tier3-threshold)
        (if (is-eq tier u4)
          (var-get tier4-threshold)
          (if (is-eq tier u5)
            (var-get tier5-threshold)
            u0
          )
        )
      )
    )
  )
)

(define-read-only (get-pool-balance)
  (var-get total-pool-balance)
)

(define-read-only (get-total-payouts)
  (var-get total-payouts-distributed)
)

(define-read-only (get-policy-counter)
  (var-get policy-counter)
)

(define-read-only (get-claim-counter)
  (var-get claim-counter)
)

(define-read-only (get-contract-owner)
  contract-owner
)

;; title: gust-exceedance-payouts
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

