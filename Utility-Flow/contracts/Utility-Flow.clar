;; Utility Flow Reputation System
;; Smart metering with IoT integration - Reputation management contract

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-USER-NOT-FOUND (err u101))
(define-constant ERR-INVALID-SCORE (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u104))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Reputation scoring parameters
(define-constant MIN-REPUTATION u0)
(define-constant MAX-REPUTATION u1000)
(define-constant INITIAL-REPUTATION u500)
(define-constant PENALTY-AMOUNT u50)
(define-constant REWARD-AMOUNT u25)

;; Data structures
(define-map user-reputation
  { user: principal }
  {
    score: uint,
    total-interactions: uint,
    positive-interactions: uint,
    negative-interactions: uint,
    last-updated: uint
  }
)

(define-map authorized-meters
  { meter-id: (string-ascii 64) }
  { 
    owner: principal,
    is-active: bool,
    reputation-threshold: uint
  }
)

(define-map reputation-history
  { user: principal, block-height: uint }
  {
    old-score: uint,
    new-score: uint,
    interaction-type: (string-ascii 32),
    meter-id: (string-ascii 64)
  }
)

;; Public functions

;; Register a new user with initial reputation
(define-public (register-user)
  (let ((user tx-sender))
    (asserts! (is-none (map-get? user-reputation { user: user })) ERR-ALREADY-EXISTS)
    (map-set user-reputation
      { user: user }
      {
        score: INITIAL-REPUTATION,
        total-interactions: u0,
        positive-interactions: u0,
        negative-interactions: u0,
        last-updated: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Register a smart meter
(define-public (register-meter (meter-id (string-ascii 64)) (threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= threshold MAX-REPUTATION) ERR-INVALID-SCORE)
    (map-set authorized-meters
      { meter-id: meter-id }
      {
        owner: tx-sender,
        is-active: true,
        reputation-threshold: threshold
      }
    )
    (ok true)
  )
)

;; Record positive interaction (accurate readings, timely payments, etc.)
(define-public (record-positive-interaction (user principal) (meter-id (string-ascii 64)))
  (let (
    (current-rep (unwrap! (get-user-reputation user) ERR-USER-NOT-FOUND))
    (meter-info (unwrap! (map-get? authorized-meters { meter-id: meter-id }) ERR-NOT-AUTHORIZED))
  )
    (asserts! (get is-active meter-info) ERR-NOT-AUTHORIZED)
    (let (
      (new-score (min (+ (get score current-rep) REWARD-AMOUNT) MAX-REPUTATION))
      (updated-rep {
        score: new-score,
        total-interactions: (+ (get total-interactions current-rep) u1),
        positive-interactions: (+ (get positive-interactions current-rep) u1),
        negative-interactions: (get negative-interactions current-rep),
        last-updated: stacks-block-height
      })
    )
      (map-set user-reputation { user: user } updated-rep)
      (map-set reputation-history
        { user: user, block-height: stacks-block-height }
        {
          old-score: (get score current-rep),
          new-score: new-score,
          interaction-type: "positive",
          meter-id: meter-id
        }
      )
      (ok new-score)
    )
  )
)

;; Record negative interaction (late payments, tampering, etc.)
(define-public (record-negative-interaction (user principal) (meter-id (string-ascii 64)))
  (let (
    (current-rep (unwrap! (get-user-reputation user) ERR-USER-NOT-FOUND))
    (meter-info (unwrap! (map-get? authorized-meters { meter-id: meter-id }) ERR-NOT-AUTHORIZED))
  )
    (asserts! (get is-active meter-info) ERR-NOT-AUTHORIZED)
    (let (
      (new-score (max (- (get score current-rep) PENALTY-AMOUNT) MIN-REPUTATION))
      (updated-rep {
        score: new-score,
        total-interactions: (+ (get total-interactions current-rep) u1),
        positive-interactions: (get positive-interactions current-rep),
        negative-interactions: (+ (get negative-interactions current-rep) u1),
        last-updated: stacks-block-height
      })
    )
      (map-set user-reputation { user: user } updated-rep)
      (map-set reputation-history
        { user: user, block-height: stacks-block-height }
        {
          old-score: (get score current-rep),
          new-score: new-score,
          interaction-type: "negative",
          meter-id: meter-id
        }
      )
      (ok new-score)
    )
  )
)

;; Check if user meets reputation threshold for a service
(define-public (check-reputation-threshold (user principal) (required-score uint))
  (let ((user-rep (unwrap! (get-user-reputation user) ERR-USER-NOT-FOUND)))
    (ok (>= (get score user-rep) required-score))
  )
)

;; Update meter status (activate/deactivate)
(define-public (update-meter-status (meter-id (string-ascii 64)) (active bool))
  (let ((meter-info (unwrap! (map-get? authorized-meters { meter-id: meter-id }) ERR-NOT-AUTHORIZED)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-meters
      { meter-id: meter-id }
      (merge meter-info { is-active: active })
    )
    (ok true)
  )
)

;; Read-only functions

;; Get user reputation details
(define-read-only (get-user-reputation (user principal))
  (map-get? user-reputation { user: user })
)

;; Get user reputation score only
(define-read-only (get-reputation-score (user principal))
  (match (map-get? user-reputation { user: user })
    rep (some (get score rep))
    none
  )
)

;; Get meter information
(define-read-only (get-meter-info (meter-id (string-ascii 64)))
  (map-get? authorized-meters { meter-id: meter-id })
)

;; Get reputation history entry
(define-read-only (get-reputation-history (user principal) (height uint))
  (map-get? reputation-history { user: user, block-height: height })
)

;; Calculate reputation percentage (0-100)
(define-read-only (get-reputation-percentage (user principal))
  (match (get-reputation-score user)
    score (some (/ (* score u100) MAX-REPUTATION))
    none
  )
)

;; Get reputation level (text description)
(define-read-only (get-reputation-level (user principal))
  (match (get-reputation-score user)
    score (if (>= score u800)
            (some "Excellent")
            (if (>= score u600)
              (some "Good")
              (if (>= score u400)
                (some "Fair")
                (if (>= score u200)
                  (some "Poor")
                  (some "Critical")
                )
              )
            )
          )
    none
  )
)

;; Check if user is eligible for premium services (score >= 700)
(define-read-only (is-premium-eligible (user principal))
  (match (get-reputation-score user)
    score (>= score u700)
    false
  )
)

;; Private functions

;; Helper function to get min value
(define-private (min (a uint) (b uint))
  (if (<= a b) a b)
)

;; Helper function to get max value
(define-private (max (a uint) (b uint))
  (if (>= a b) a b)
)