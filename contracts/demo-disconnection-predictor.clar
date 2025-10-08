;; title: demo-disconnection-predictor
;; version: 1.0.0
;; summary: Guarantees WiFi failure occurs exactly when you say "let me show you this cool feature"
;; description: A supernatural network orchestration contract that predicts and manages demo disconnections

;; token definitions
(define-fungible-token spite-token)

;; constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-PREDICTION (err u101))
(define-constant ERR-INSUFFICIENT-STAKE (err u102))
(define-constant ERR-PREDICTION-EXPIRED (err u103))
(define-constant ERR-ALREADY-REGISTERED (err u104))
(define-constant ERR-NOT-FOUND (err u105))
(define-constant ERR-INVALID-TIMING (err u106))
(define-constant ERR-CONTRACT-PAUSED (err u107))

(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-STAKE-AMOUNT u1000)
(define-constant MAX-PREDICTION-WINDOW u86400)
(define-constant SPITE-MULTIPLIER u10)
(define-constant ACCURACY-THRESHOLD u80)

;; data vars
(define-data-var contract-paused bool false)
(define-data-var total-predictions uint u0)
(define-data-var successful-predictions uint u0)
(define-data-var total-spite-events uint u0)
(define-data-var current-prediction-id uint u0)
(define-data-var spite-reward-pool uint u0)

;; data maps
(define-map predictions uint {
  predictor: principal,
  target-phrase: (string-ascii 100),
  predicted-failure-time: uint,
  actual-failure-time: (optional uint),
  stake-amount: uint,
  spite-level: uint,
  accuracy-score: uint,
  is-active: bool,
  stacks-block-height: uint,
  reward-claimed: bool
})

(define-map user-stats principal {
  total-predictions: uint,
  successful-predictions: uint,
  total-staked: uint,
  total-rewards: uint,
  accuracy-rate: uint,
  spite-score: uint,
  last-prediction-stacks-block-height: uint,
  is-registered: bool
})

(define-map spite-events uint {
  trigger-phrase: (string-ascii 100),
  event-time: uint,
  severity: uint,
  affected-users: uint,
  prediction-id: (optional uint),
  stacks-block-recorded: uint
})

(define-map active-demos principal {
  demo-id: uint,
  start-time: uint,
  presenter: principal,
  attendee-count: uint,
  spite-factor: uint,
  vulnerability-window: uint
})

;; public functions

;; Register a new user for spite predictions
(define-public (register-user)
  (let ((user-data (default-to 
    { total-predictions: u0, successful-predictions: u0, total-staked: u0, 
      total-rewards: u0, accuracy-rate: u0, spite-score: u0, 
      last-prediction-stacks-block-height: u0, is-registered: false } 
    (map-get? user-stats tx-sender))))
    (if (get is-registered user-data)
      ERR-ALREADY-REGISTERED
      (begin
        (map-set user-stats tx-sender (merge user-data { is-registered: true }))
        (try! (ft-mint? spite-token u500 tx-sender))
        (ok true)
      )
    )
  )
)

;; Create a new disconnection prediction
(define-public (create-prediction (target-phrase (string-ascii 100)) (failure-time uint) (stake uint))
  (let (
    (prediction-id (+ (var-get current-prediction-id) u1))
    (user-data (unwrap! (map-get? user-stats tx-sender) ERR-NOT-AUTHORIZED))
  )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (get is-registered user-data) ERR-NOT-AUTHORIZED)
    (asserts! (>= stake MIN-STAKE-AMOUNT) ERR-INSUFFICIENT-STAKE)
    (asserts! (<= failure-time (+ stacks-block-height MAX-PREDICTION-WINDOW)) ERR-INVALID-TIMING)
    
    (try! (ft-burn? spite-token stake tx-sender))
    
    (map-set predictions prediction-id {
      predictor: tx-sender,
      target-phrase: target-phrase,
      predicted-failure-time: failure-time,
      actual-failure-time: none,
      stake-amount: stake,
      spite-level: (calculate-spite-level target-phrase),
      accuracy-score: u0,
      is-active: true,
      stacks-block-height: stacks-block-height,
      reward-claimed: false
    })
    
    (var-set current-prediction-id prediction-id)
    (var-set total-predictions (+ (var-get total-predictions) u1))
    
    (map-set user-stats tx-sender (merge user-data {
      total-predictions: (+ (get total-predictions user-data) u1),
      total-staked: (+ (get total-staked user-data) stake),
      last-prediction-stacks-block-height: stacks-block-height
    }))
    
    (ok prediction-id)
  )
)

;; Report a spite event (network disconnection)
(define-public (report-spite-event (trigger-phrase (string-ascii 100)) (severity uint) (affected-count uint))
  (let (
    (event-id (+ (var-get total-spite-events) u1))
    (matching-prediction (find-matching-prediction trigger-phrase))
  )
    (map-set spite-events event-id {
      trigger-phrase: trigger-phrase,
      event-time: stacks-block-height,
      severity: severity,
      affected-users: affected-count,
      prediction-id: matching-prediction,
      stacks-block-recorded: stacks-block-height
    })
    
    (var-set total-spite-events event-id)
    
    ;; Process matching predictions
    (match matching-prediction
      prediction-id (process-prediction-match prediction-id stacks-block-height)
      true
    )
    
    (ok event-id)
  )
)

;; Start a demo session
(define-public (start-demo (attendee-count uint))
  (let ((demo-data {
    demo-id: (+ (var-get total-spite-events) u1),
    start-time: stacks-block-height,
    presenter: tx-sender,
    attendee-count: attendee-count,
    spite-factor: (calculate-demo-spite-factor attendee-count),
    vulnerability-window: (+ stacks-block-height u100)
  }))
    (map-set active-demos tx-sender demo-data)
    (ok (get demo-id demo-data))
  )
)

;; Claim rewards for successful predictions
(define-public (claim-prediction-reward (prediction-id uint))
  (let ((prediction-data (unwrap! (map-get? predictions prediction-id) ERR-NOT-FOUND)))
    (asserts! (is-eq (get predictor prediction-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get reward-claimed prediction-data)) ERR-NOT-FOUND)
    (asserts! (> (get accuracy-score prediction-data) ACCURACY-THRESHOLD) ERR-INVALID-PREDICTION)
    
    (let (
      (reward-amount (* (get stake-amount prediction-data) SPITE-MULTIPLIER))
      (user-data (unwrap! (map-get? user-stats tx-sender) ERR-NOT-AUTHORIZED))
    )
      (try! (ft-mint? spite-token reward-amount tx-sender))
      
      (map-set predictions prediction-id (merge prediction-data { reward-claimed: true }))
      (map-set user-stats tx-sender (merge user-data {
        total-rewards: (+ (get total-rewards user-data) reward-amount)
      }))
      
      (ok reward-amount)
    )
  )
)

;; Pause/unpause contract (admin only)
(define-public (set-contract-pause (paused bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused paused)
    (ok paused)
  )
)

;; read only functions

;; Get prediction details
(define-read-only (get-prediction (prediction-id uint))
  (map-get? predictions prediction-id)
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats user)
)

;; Get spite event details
(define-read-only (get-spite-event (event-id uint))
  (map-get? spite-events event-id)
)

;; Get active demo for user
(define-read-only (get-active-demo (presenter principal))
  (map-get? active-demos presenter)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-predictions: (var-get total-predictions),
    successful-predictions: (var-get successful-predictions),
    total-spite-events: (var-get total-spite-events),
    current-prediction-id: (var-get current-prediction-id),
    spite-reward-pool: (var-get spite-reward-pool),
    contract-paused: (var-get contract-paused)
  }
)

;; Check if phrase contains demo keywords
(define-read-only (contains-demo-keywords (phrase (string-ascii 100)))
  (> (len phrase) u10)
)

;; private functions

;; Calculate spite level based on target phrase
(define-private (calculate-spite-level (phrase (string-ascii 100)))
  (if (contains-demo-keywords phrase)
    (* u20 (len phrase))
    (* u5 (len phrase))
  )
)

;; Find matching prediction for a spite event
(define-private (find-matching-prediction (trigger-phrase (string-ascii 100)))
  (let ((current-id (var-get current-prediction-id)))
    (if (> current-id u0)
      (match (map-get? predictions current-id)
        prediction-data 
          (if (and 
                (get is-active prediction-data)
                (> (len (get target-phrase prediction-data)) u5)
              )
            (some current-id)
            none
          )
        none
      )
      none
    )
  )
)

;; Process prediction match and calculate accuracy
(define-private (process-prediction-match (prediction-id uint) (actual-time uint))
  (match (map-get? predictions prediction-id)
    prediction-data
      (let (
        (time-diff (if (>= actual-time (get predicted-failure-time prediction-data))
                     (- actual-time (get predicted-failure-time prediction-data))
                     (- (get predicted-failure-time prediction-data) actual-time)))
        (accuracy (if (<= time-diff u10)
                    u100
                    (if (<= time-diff u50)
                      u80
                      (if (<= time-diff u100)
                        u60
                        u20))))
        (user-data (unwrap-panic (map-get? user-stats (get predictor prediction-data))))
      )
        (map-set predictions prediction-id (merge prediction-data {
          actual-failure-time: (some actual-time),
          accuracy-score: accuracy,
          is-active: false
        }))
        
        (if (>= accuracy ACCURACY-THRESHOLD)
          (begin
            (var-set successful-predictions (+ (var-get successful-predictions) u1))
            (map-set user-stats (get predictor prediction-data) (merge user-data {
              successful-predictions: (+ (get successful-predictions user-data) u1),
              spite-score: (+ (get spite-score user-data) (get spite-level prediction-data)),
              accuracy-rate: (/ (* (+ (get successful-predictions user-data) u1) u100) 
                               (get total-predictions user-data))
            }))
          )
          true
        )
        
        true
      )
    false
  )
)

;; Calculate demo spite factor based on attendee count
(define-private (calculate-demo-spite-factor (attendees uint))
  (if (>= attendees u50)
    u100
    (if (>= attendees u20)
      u75
      (if (>= attendees u10)
        u50
        u25
      )
    )
  )
)