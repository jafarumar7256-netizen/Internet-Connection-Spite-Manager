;; title: video-call-bandwidth-vampire
;; version: 1.0.0
;; summary: Drains connection speed the moment you unmute during important client presentations
;; description: A malevolent bandwidth management system that orchestrates network slowdowns

;; token definitions
(define-fungible-token vampire-token)

;; constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-CALL (err u201))
(define-constant ERR-INSUFFICIENT-BLOOD (err u202))
(define-constant ERR-CALL-NOT-ACTIVE (err u203))
(define-constant ERR-ALREADY-VAMPIRED (err u204))
(define-constant ERR-NOT-FOUND (err u205))
(define-constant ERR-INVALID-PARTICIPANT (err u206))
(define-constant ERR-CONTRACT-SLEEPING (err u207))

(define-constant VAMPIRE-MASTER tx-sender)
(define-constant MIN-BLOOD-STAKE u500)
(define-constant MAX-BANDWIDTH-DRAIN u95)
(define-constant VAMPIRE-MULTIPLIER u15)
(define-constant PRESENTATION-BONUS u200)
(define-constant CLIENT-IMPORTANCE-FACTOR u50)

;; data vars
(define-data-var contract-awake bool true)
(define-data-var total-video-calls uint u0)
(define-data-var total-bandwidth-drained uint u0)
(define-data-var active-vampires uint u0)
(define-data-var current-call-id uint u0)
(define-data-var blood-pool uint u0)
(define-data-var spite-intensity uint u10)

;; data maps
(define-map video-calls uint {
  host: principal,
  call-title: (string-ascii 100),
  participant-count: uint,
  start-time: uint,
  end-time: (optional uint),
  importance-level: uint,
  client-count: uint,
  bandwidth-drained: uint,
  vampire-attacks: uint,
  is-presentation: bool,
  total-damage: uint
})

(define-map vampire-participants principal {
  total-calls-vampired: uint,
  total-blood-staked: uint,
  total-damage-dealt: uint,
  total-rewards: uint,
  vampire-level: uint,
  last-attack-stacks-block-height: uint,
  is-registered: bool,
  stealth-mode: bool
})

(define-map call-participants { call-id: uint, participant: principal } {
  joined-at: uint,
  unmute-count: uint,
  bandwidth-consumed: uint,
  vulnerability-score: uint,
  has-been-vampired: bool,
  last-unmute-time: uint
})

(define-map bandwidth-attacks uint {
  call-id: uint,
  attacker: principal,
  target: principal,
  attack-time: uint,
  bandwidth-stolen: uint,
  attack-method: (string-ascii 50),
  success-rate: uint,
  spite-score: uint,
  stacks-block-height: uint
})

(define-map active-presentations principal {
  presentation-id: uint,
  title: (string-ascii 100),
  audience-size: uint,
  criticality: uint,
  vampire-target: bool,
  protection-level: uint
})

;; public functions

;; Register as a bandwidth vampire
(define-public (register-vampire)
  (let ((vampire-data (default-to 
    { total-calls-vampired: u0, total-blood-staked: u0, total-damage-dealt: u0,
      total-rewards: u0, vampire-level: u1, last-attack-stacks-block-height: u0,
      is-registered: false, stealth-mode: false }
    (map-get? vampire-participants tx-sender))))
    (if (get is-registered vampire-data)
      ERR-ALREADY-VAMPIRED
      (begin
        (map-set vampire-participants tx-sender (merge vampire-data { is-registered: true }))
        (try! (ft-mint? vampire-token u1000 tx-sender))
        (var-set active-vampires (+ (var-get active-vampires) u1))
        (ok true)
      )
    )
  )
)

;; Start a video call session
(define-public (start-video-call (title (string-ascii 100)) (participant-count uint) (client-count uint))
  (let (
    (call-id (+ (var-get current-call-id) u1))
    (importance (calculate-importance-level title client-count))
    (is-presentation (is-critical-presentation title))
  )
    (asserts! (var-get contract-awake) ERR-CONTRACT-SLEEPING)
    
    (map-set video-calls call-id {
      host: tx-sender,
      call-title: title,
      participant-count: participant-count,
      start-time: stacks-block-height,
      end-time: none,
      importance-level: importance,
      client-count: client-count,
      bandwidth-drained: u0,
      vampire-attacks: u0,
      is-presentation: is-presentation,
      total-damage: u0
    })
    
    (var-set current-call-id call-id)
    (var-set total-video-calls (+ (var-get total-video-calls) u1))
    
    (if is-presentation
      (map-set active-presentations tx-sender {
        presentation-id: call-id,
        title: title,
        audience-size: participant-count,
        criticality: importance,
        vampire-target: true,
        protection-level: u0
      })
      true
    )
    
    (ok call-id)
  )
)

;; Join a video call as participant
(define-public (join-call (call-id uint))
  (let (
    (call-data (unwrap! (map-get? video-calls call-id) ERR-NOT-FOUND))
    (vulnerability (calculate-participant-vulnerability tx-sender))
  )
    (asserts! (is-none (get end-time call-data)) ERR-CALL-NOT-ACTIVE)
    
    (map-set call-participants { call-id: call-id, participant: tx-sender } {
      joined-at: stacks-block-height,
      unmute-count: u0,
      bandwidth-consumed: u0,
      vulnerability-score: vulnerability,
      has-been-vampired: false,
      last-unmute-time: u0
    })
    
    (ok true)
  )
)

;; Unmute in video call (triggers vampire attacks)
(define-public (unmute-in-call (call-id uint))
  (let (
    (call-data (unwrap! (map-get? video-calls call-id) ERR-NOT-FOUND))
    (participant-key { call-id: call-id, participant: tx-sender })
    (participant-data (unwrap! (map-get? call-participants participant-key) ERR-INVALID-PARTICIPANT))
  )
    (asserts! (is-none (get end-time call-data)) ERR-CALL-NOT-ACTIVE)
    
    (map-set call-participants participant-key (merge participant-data {
      unmute-count: (+ (get unmute-count participant-data) u1),
      last-unmute-time: stacks-block-height
    }))
    
    ;; Trigger vampire attacks if this is an important call
    (if (>= (get importance-level call-data) u50)
      (trigger-vampire-swarm call-id tx-sender)
      u0
    )
    
    (ok true)
  )
)

;; Execute bandwidth vampire attack
(define-public (execute-vampire-attack (call-id uint) (target principal) (blood-stake uint) (attack-method (string-ascii 50)))
  (let (
    (call-data (unwrap! (map-get? video-calls call-id) ERR-NOT-FOUND))
    (vampire-data (unwrap! (map-get? vampire-participants tx-sender) ERR-NOT-AUTHORIZED))
    (participant-key { call-id: call-id, participant: target })
    (target-data (unwrap! (map-get? call-participants participant-key) ERR-INVALID-PARTICIPANT))
    (attack-id (+ (var-get total-bandwidth-drained) u1))
  )
    (asserts! (get is-registered vampire-data) ERR-NOT-AUTHORIZED)
    (asserts! (>= blood-stake MIN-BLOOD-STAKE) ERR-INSUFFICIENT-BLOOD)
    (asserts! (is-none (get end-time call-data)) ERR-CALL-NOT-ACTIVE)
    (asserts! (not (get has-been-vampired target-data)) ERR-ALREADY-VAMPIRED)
    
    (try! (ft-burn? vampire-token blood-stake tx-sender))
    
    (let (
      (bandwidth-stolen (calculate-bandwidth-drain 
        (get vulnerability-score target-data)
        (get importance-level call-data)
        blood-stake))
      (spite-multiplier (if (get is-presentation call-data) u3 u1))
      (total-spite (* bandwidth-stolen spite-multiplier))
    )
      (map-set bandwidth-attacks attack-id {
        call-id: call-id,
        attacker: tx-sender,
        target: target,
        attack-time: stacks-block-height,
        bandwidth-stolen: bandwidth-stolen,
        attack-method: attack-method,
        success-rate: (if (<= bandwidth-stolen u100) bandwidth-stolen u100),
        spite-score: total-spite,
        stacks-block-height: stacks-block-height
      })
      
      (map-set call-participants participant-key (merge target-data {
        has-been-vampired: true,
        bandwidth-consumed: (+ (get bandwidth-consumed target-data) bandwidth-stolen)
      }))
      
      (map-set video-calls call-id (merge call-data {
        bandwidth-drained: (+ (get bandwidth-drained call-data) bandwidth-stolen),
        vampire-attacks: (+ (get vampire-attacks call-data) u1),
        total-damage: (+ (get total-damage call-data) total-spite)
      }))
      
      (map-set vampire-participants tx-sender (merge vampire-data {
        total-calls-vampired: (+ (get total-calls-vampired vampire-data) u1),
        total-blood-staked: (+ (get total-blood-staked vampire-data) blood-stake),
        total-damage-dealt: (+ (get total-damage-dealt vampire-data) total-spite),
        last-attack-stacks-block-height: stacks-block-height,
        vampire-level: (calculate-vampire-level 
          (+ (get total-damage-dealt vampire-data) total-spite))
      }))
      
      (var-set total-bandwidth-drained (+ (var-get total-bandwidth-drained) bandwidth-stolen))
      
      (ok { attack-id: attack-id, bandwidth-stolen: bandwidth-stolen, spite-score: total-spite })
    )
  )
)

;; End video call and process rewards
(define-public (end-video-call (call-id uint))
  (let ((call-data (unwrap! (map-get? video-calls call-id) ERR-NOT-FOUND)))
    (asserts! (is-eq (get host call-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (get end-time call-data)) ERR-CALL-NOT-ACTIVE)
    
    (map-set video-calls call-id (merge call-data { end-time: (some stacks-block-height) }))
    
    ;; Remove from active presentations if applicable
    (if (get is-presentation call-data)
      (map-delete active-presentations tx-sender)
      true
    )
    
    (ok true)
  )
)

;; Claim vampire rewards
(define-public (claim-vampire-rewards (attack-id uint))
  (let ((attack-data (unwrap! (map-get? bandwidth-attacks attack-id) ERR-NOT-FOUND)))
    (asserts! (is-eq (get attacker attack-data) tx-sender) ERR-NOT-AUTHORIZED)
    
    (let (
      (reward-amount (* (get spite-score attack-data) VAMPIRE-MULTIPLIER))
      (vampire-data (unwrap! (map-get? vampire-participants tx-sender) ERR-NOT-AUTHORIZED))
    )
      (try! (ft-mint? vampire-token reward-amount tx-sender))
      
      (map-set vampire-participants tx-sender (merge vampire-data {
        total-rewards: (+ (get total-rewards vampire-data) reward-amount)
      }))
      
      (ok reward-amount)
    )
  )
)

;; Toggle contract sleep mode (vampire master only)
(define-public (set-contract-sleep (sleeping bool))
  (begin
    (asserts! (is-eq tx-sender VAMPIRE-MASTER) ERR-NOT-AUTHORIZED)
    (var-set contract-awake (not sleeping))
    (ok (not sleeping))
  )
)

;; read only functions

;; Get video call details
(define-read-only (get-video-call (call-id uint))
  (map-get? video-calls call-id)
)

;; Get vampire participant stats
(define-read-only (get-vampire-stats (vampire principal))
  (map-get? vampire-participants vampire)
)

;; Get call participant details
(define-read-only (get-call-participant (call-id uint) (participant principal))
  (map-get? call-participants { call-id: call-id, participant: participant })
)

;; Get bandwidth attack details
(define-read-only (get-bandwidth-attack (attack-id uint))
  (map-get? bandwidth-attacks attack-id)
)

;; Get active presentation
(define-read-only (get-active-presentation (presenter principal))
  (map-get? active-presentations presenter)
)

;; Get contract statistics
(define-read-only (get-vampire-stats-global)
  {
    total-video-calls: (var-get total-video-calls),
    total-bandwidth-drained: (var-get total-bandwidth-drained),
    active-vampires: (var-get active-vampires),
    current-call-id: (var-get current-call-id),
    blood-pool: (var-get blood-pool),
    spite-intensity: (var-get spite-intensity),
    contract-awake: (var-get contract-awake)
  }
)

;; Check if call title indicates high importance
(define-read-only (is-critical-presentation (title (string-ascii 100)))
  (> (len title) u15)
)

;; private functions

;; Calculate importance level based on title and client count
(define-private (calculate-importance-level (title (string-ascii 100)) (clients uint))
  (let (
    (base-importance (* clients CLIENT-IMPORTANCE-FACTOR))
    (title-bonus (if (is-critical-presentation title) PRESENTATION-BONUS u0))
  )
    (if (<= (+ base-importance title-bonus) u100) (+ base-importance title-bonus) u100)
  )
)

;; Calculate participant vulnerability score
(define-private (calculate-participant-vulnerability (participant principal))
  (let ((participant-history (map-get? vampire-participants participant)))
    (match participant-history
      history-data (if (get stealth-mode history-data) u20 u80)
      u50
    )
  )
)

;; Calculate bandwidth drain amount
(define-private (calculate-bandwidth-drain (vulnerability uint) (importance uint) (blood-stake uint))
  (let (
    (base-drain (* vulnerability importance))
    (stake-multiplier (/ blood-stake u100))
    (total-drain (* base-drain stake-multiplier))
  )
    (if (<= (/ total-drain u100) MAX-BANDWIDTH-DRAIN) (/ total-drain u100) MAX-BANDWIDTH-DRAIN)
  )
)

;; Calculate vampire level based on total damage
(define-private (calculate-vampire-level (total-damage uint))
  (if (>= total-damage u10000)
    u10
    (if (>= total-damage u5000)
      u8
      (if (>= total-damage u2000)
        u6
        (if (>= total-damage u1000)
          u4
          (if (>= total-damage u500)
            u3
            u1
          )
        )
      )
    )
  )
)

;; Trigger automatic vampire attacks on unmute
(define-private (trigger-vampire-swarm (call-id uint) (target principal))
  (let (
    (vampire-count (var-get active-vampires))
    (spite-level (var-get spite-intensity))
  )
    ;; This would trigger multiple vampire attacks in a real implementation
    ;; For now, we just increase the spite intensity
    (var-set spite-intensity (if (<= (+ spite-level u5) u100) (+ spite-level u5) u100))
    spite-level
  )
)