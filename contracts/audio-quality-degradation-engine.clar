;; Audio Quality Degradation Engine
;; Ensures the most important speaker has connection issues exactly when they reach their key point
;; This contract manages timing algorithms and speaker priority detection to maximize impact at critical moments

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-PARAMS (err u103))
(define-constant ERR-UNAUTHORIZED (err u104))

;; Maximum values for validation
(define-constant MAX-SPEAKERS u1000)
(define-constant MAX-PRIORITY u100)
(define-constant MAX-DEGRADATION-LEVEL u10)
(define-constant MIN-DEGRADATION-DURATION u1)
(define-constant MAX-DEGRADATION-DURATION u300)

;; Data Maps and Variables
(define-map speakers
  { speaker-id: uint }
  {
    address: principal,
    importance-level: uint,
    current-status: (string-ascii 20),
    degradation-count: uint,
    last-degradation: uint,
    is-active: bool
  }
)

(define-map meeting-sessions
  { session-id: uint }
  {
    host: principal,
    start-time: uint,
    duration: uint,
    participant-count: uint,
    degradation-events: uint,
    is-active: bool
  }
)

(define-map degradation-events
  { event-id: uint }
  {
    session-id: uint,
    speaker-id: uint,
    degradation-type: (string-ascii 30),
    intensity-level: uint,
    duration: uint,
    timestamp: uint,
    success-rate: uint
  }
)

(define-map speaker-analytics
  { speaker-id: uint }
  {
    total-speaking-time: uint,
    interruption-count: uint,
    key-moment-detections: uint,
    avg-degradation-impact: uint,
    recovery-time: uint
  }
)

;; Global state variables
(define-data-var next-speaker-id uint u1)
(define-data-var next-session-id uint u1)
(define-data-var next-event-id uint u1)
(define-data-var total-speakers uint u0)
(define-data-var active-sessions uint u0)
(define-data-var degradation-algorithm-version uint u1)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (validate-speaker-params (importance uint) (address principal))
  (and 
    (> importance u0)
    (<= importance MAX-PRIORITY)
    (not (is-eq address 'SP000000000000000000002Q6VF78))
  )
)

(define-private (calculate-degradation-timing (importance uint) (session-duration uint))
  (let (
    (base-delay (/ session-duration u4))
    (importance-multiplier (- MAX-PRIORITY importance))
    (random-factor (mod stacks-block-height u30))
  )
    (+ base-delay (* importance-multiplier u5) random-factor)
  )
)

(define-private (determine-degradation-type (importance uint))
  (if (>= importance u80)
    "audio-drop"
    (if (>= importance u60)
      "static-injection"
      (if (>= importance u40)
        "echo-chamber"
        "bandwidth-throttle"
      )
    )
  )
)

(define-private (calculate-success-rate (intensity uint) (speaker-importance uint))
  (let (
    (base-rate u85)
    (intensity-bonus (* intensity u3))
    (importance-bonus (* speaker-importance u2))
  )
    (+ base-rate intensity-bonus importance-bonus)
  )
)

(define-private (update-speaker-analytics (speaker-id uint) (degradation-impact uint))
  (let (
    (current-analytics (default-to 
      { total-speaking-time: u0, interruption-count: u0, key-moment-detections: u0, avg-degradation-impact: u0, recovery-time: u0 }
      (map-get? speaker-analytics { speaker-id: speaker-id })
    ))
  )
    (map-set speaker-analytics
      { speaker-id: speaker-id }
      {
        total-speaking-time: (get total-speaking-time current-analytics),
        interruption-count: (+ (get interruption-count current-analytics) u1),
        key-moment-detections: (+ (get key-moment-detections current-analytics) u1),
        avg-degradation-impact: (/ (+ (* (get avg-degradation-impact current-analytics) 
                                        (get interruption-count current-analytics))
                                      degradation-impact)
                                   (+ (get interruption-count current-analytics) u1)),
        recovery-time: (+ (get recovery-time current-analytics) (* degradation-impact u15))
      }
    )
  )
)

;; Public Functions

(define-public (register-speaker (address principal) (importance-level uint))
  (let (
    (speaker-id (var-get next-speaker-id))
  )
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (validate-speaker-params importance-level address) ERR-INVALID-PARAMS)
    (asserts! (< (var-get total-speakers) MAX-SPEAKERS) ERR-INVALID-PARAMS)
    
    (map-set speakers
      { speaker-id: speaker-id }
      {
        address: address,
        importance-level: importance-level,
        current-status: "registered",
        degradation-count: u0,
        last-degradation: u0,
        is-active: true
      }
    )
    
    (var-set next-speaker-id (+ speaker-id u1))
    (var-set total-speakers (+ (var-get total-speakers) u1))
    
    (ok speaker-id)
  )
)

(define-public (start-meeting-session (duration uint) (participant-count uint))
  (let (
    (session-id (var-get next-session-id))
  )
    (asserts! (> duration u0) ERR-INVALID-PARAMS)
    (asserts! (> participant-count u0) ERR-INVALID-PARAMS)
    
    (map-set meeting-sessions
      { session-id: session-id }
      {
        host: tx-sender,
        start-time: stacks-block-height,
        duration: duration,
        participant-count: participant-count,
        degradation-events: u0,
        is-active: true
      }
    )
    
    (var-set next-session-id (+ session-id u1))
    (var-set active-sessions (+ (var-get active-sessions) u1))
    
    (ok session-id)
  )
)

(define-public (trigger-audio-degradation (session-id uint) (speaker-id uint) (intensity-level uint))
  (let (
    (event-id (var-get next-event-id))
    (session-data (unwrap! (map-get? meeting-sessions { session-id: session-id }) ERR-NOT-FOUND))
    (speaker-data (unwrap! (map-get? speakers { speaker-id: speaker-id }) ERR-NOT-FOUND))
    (degradation-type (determine-degradation-type (get importance-level speaker-data)))
    (degradation-duration (calculate-degradation-timing (get importance-level speaker-data) (get duration session-data)))
    (success-rate (calculate-success-rate intensity-level (get importance-level speaker-data)))
  )
    (asserts! (get is-active session-data) ERR-INVALID-PARAMS)
    (asserts! (get is-active speaker-data) ERR-INVALID-PARAMS)
    (asserts! (and (>= intensity-level u1) (<= intensity-level MAX-DEGRADATION-LEVEL)) ERR-INVALID-PARAMS)
    
    ;; Record degradation event
    (map-set degradation-events
      { event-id: event-id }
      {
        session-id: session-id,
        speaker-id: speaker-id,
        degradation-type: degradation-type,
        intensity-level: intensity-level,
        duration: degradation-duration,
        timestamp: stacks-block-height,
        success-rate: success-rate
      }
    )
    
    ;; Update speaker status
    (map-set speakers
      { speaker-id: speaker-id }
      (merge (unwrap-panic (map-get? speakers { speaker-id: speaker-id }))
        {
          current-status: "degraded",
          degradation-count: (+ (get degradation-count speaker-data) u1),
          last-degradation: stacks-block-height
        }
      )
    )
    
    ;; Update session statistics
    (map-set meeting-sessions
      { session-id: session-id }
      (merge session-data
        {
          degradation-events: (+ (get degradation-events session-data) u1)
        }
      )
    )
    
    ;; Update analytics
    (update-speaker-analytics speaker-id intensity-level)
    
    (var-set next-event-id (+ event-id u1))
    
    (ok {
      event-id: event-id,
      degradation-type: degradation-type,
      estimated-duration: degradation-duration,
      success-rate: success-rate
    })
  )
)

(define-public (end-meeting-session (session-id uint))
  (let (
    (session-data (unwrap! (map-get? meeting-sessions { session-id: session-id }) ERR-NOT-FOUND))
  )
    (asserts! (or (is-eq tx-sender (get host session-data)) (is-contract-owner)) ERR-UNAUTHORIZED)
    (asserts! (get is-active session-data) ERR-INVALID-PARAMS)
    
    (map-set meeting-sessions
      { session-id: session-id }
      (merge session-data { is-active: false })
    )
    
    (var-set active-sessions (- (var-get active-sessions) u1))
    
    (ok true)
  )
)

(define-public (update-speaker-importance (speaker-id uint) (new-importance uint))
  (let (
    (speaker-data (unwrap! (map-get? speakers { speaker-id: speaker-id }) ERR-NOT-FOUND))
  )
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (and (> new-importance u0) (<= new-importance MAX-PRIORITY)) ERR-INVALID-PARAMS)
    
    (map-set speakers
      { speaker-id: speaker-id }
      (merge speaker-data { importance-level: new-importance })
    )
    
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-speaker-info (speaker-id uint))
  (map-get? speakers { speaker-id: speaker-id })
)

(define-read-only (get-session-info (session-id uint))
  (map-get? meeting-sessions { session-id: session-id })
)

(define-read-only (get-degradation-event (event-id uint))
  (map-get? degradation-events { event-id: event-id })
)

(define-read-only (get-speaker-analytics (speaker-id uint))
  (map-get? speaker-analytics { speaker-id: speaker-id })
)

(define-read-only (get-system-stats)
  {
    total-speakers: (var-get total-speakers),
    active-sessions: (var-get active-sessions),
    algorithm-version: (var-get degradation-algorithm-version),
    next-speaker-id: (var-get next-speaker-id),
    next-session-id: (var-get next-session-id),
    next-event-id: (var-get next-event-id)
  }
)
