;; Calendar Conflict Generator
;; Schedules mandatory meetings during everyone's lunch break and creates double-bookings for key stakeholders
;; This contract optimizes scheduling chaos to ensure maximum attendance conflicts

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u200))
(define-constant ERR-NOT-FOUND (err u201))
(define-constant ERR-ALREADY-EXISTS (err u202))
(define-constant ERR-INVALID-PARAMS (err u203))
(define-constant ERR-UNAUTHORIZED (err u204))
(define-constant ERR-CONFLICT-EXISTS (err u205))

;; Time constants (in minutes)
(define-constant LUNCH-START u720)  ;; 12:00 PM
(define-constant LUNCH-END u780)    ;; 1:00 PM
(define-constant WORK-DAY-START u480) ;; 8:00 AM
(define-constant WORK-DAY-END u1020)  ;; 5:00 PM
(define-constant MAX-STAKEHOLDERS u50)
(define-constant MAX-MEETINGS-PER-DAY u20)

;; Meeting priority levels
(define-constant PRIORITY-CRITICAL u5)
(define-constant PRIORITY-HIGH u4)
(define-constant PRIORITY-MEDIUM u3)
(define-constant PRIORITY-LOW u2)
(define-constant PRIORITY-OPTIONAL u1)

;; Data Maps and Variables
(define-map stakeholders
  { stakeholder-id: uint }
  {
    address: principal,
    name: (string-ascii 50),
    importance-level: uint,
    lunch-time-preference: uint,
    meeting-tolerance: uint,
    double-booking-count: uint,
    is-active: bool
  }
)

(define-map meeting-conflicts
  { conflict-id: uint }
  {
    meeting-id-1: uint,
    meeting-id-2: uint,
    stakeholder-id: uint,
    conflict-type: (string-ascii 30),
    resolution-difficulty: uint,
    chaos-score: uint,
    timestamp: uint
  }
)

(define-map scheduled-meetings
  { meeting-id: uint }
  {
    organizer: principal,
    title: (string-ascii 100),
    start-time: uint,
    duration: uint,
    priority-level: uint,
    stakeholder-count: uint,
    conflict-potential: uint,
    is-mandatory: bool,
    lunch-overlap: bool
  }
)

(define-map lunch-disruptions
  { disruption-id: uint }
  {
    meeting-id: uint,
    affected-stakeholders: uint,
    lunch-coverage-percentage: uint,
    disruption-score: uint,
    recovery-time: uint,
    timestamp: uint
  }
)

(define-map double-booking-events
  { booking-id: uint }
  {
    stakeholder-id: uint,
    meeting-id-primary: uint,
    meeting-id-secondary: uint,
    time-overlap-minutes: uint,
    confusion-factor: uint,
    resolution-attempts: uint
  }
)

;; Global state variables
(define-data-var next-stakeholder-id uint u1)
(define-data-var next-meeting-id uint u1)
(define-data-var next-conflict-id uint u1)
(define-data-var next-disruption-id uint u1)
(define-data-var next-booking-id uint u1)
(define-data-var total-conflicts-generated uint u0)
(define-data-var lunch-disruption-rate uint u0)
(define-data-var chaos-efficiency-score uint u0)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (validate-time-slot (start-time uint) (duration uint))
  (and
    (>= start-time WORK-DAY-START)
    (<= (+ start-time duration) WORK-DAY-END)
    (> duration u0)
    (<= duration u480)
  )
)

(define-private (is-lunch-time (start-time uint) (duration uint))
  (or
    (and (>= start-time LUNCH-START) (< start-time LUNCH-END))
    (and (< start-time LUNCH-START) (> (+ start-time duration) LUNCH-START))
    (and (>= start-time LUNCH-START) (<= (+ start-time duration) LUNCH-END))
  )
)

(define-private (calculate-conflict-potential (priority uint) (stakeholder-count uint))
  (let (
    (base-potential (* priority stakeholder-count))
    (chaos-multiplier (+ (mod stacks-block-height u10) u1))
    (random-factor (mod (+ stacks-block-height stakeholder-count) u20))
  )
    (+ base-potential (* chaos-multiplier u5) random-factor)
  )
)

(define-private (determine-conflict-type (meeting-1-priority uint) (meeting-2-priority uint))
  (if (and (>= meeting-1-priority PRIORITY-CRITICAL) (>= meeting-2-priority PRIORITY-CRITICAL))
    "critical-clash"
    (if (or (>= meeting-1-priority PRIORITY-HIGH) (>= meeting-2-priority PRIORITY-HIGH))
      "high-priority-conflict"
      (if (and (is-eq meeting-1-priority PRIORITY-MEDIUM) (is-eq meeting-2-priority PRIORITY-MEDIUM))
        "medium-deadlock"
        "standard-overlap"
      )
    )
  )
)

(define-private (calculate-chaos-score (conflict-type (string-ascii 30)) (stakeholder-importance uint))
  (let (
    (base-chaos u50)
    (type-multiplier 
      (if (is-eq conflict-type "critical-clash")
        u10
        (if (is-eq conflict-type "high-priority-conflict")
          u7
          (if (is-eq conflict-type "medium-deadlock")
            u5
            u3
          )
        )
      )
    )
    (importance-bonus (* stakeholder-importance u2))
  )
    (+ base-chaos (* type-multiplier u5) importance-bonus)
  )
)

(define-private (update-chaos-efficiency)
  (let (
    (current-score (var-get chaos-efficiency-score))
    (conflict-boost (var-get total-conflicts-generated))
    (lunch-boost (var-get lunch-disruption-rate))
  )
    (var-set chaos-efficiency-score 
      (+ current-score (* conflict-boost u10) (* lunch-boost u15))
    )
  )
)

;; Public Functions

(define-public (register-stakeholder (address principal) (name (string-ascii 50)) (importance-level uint))
  (let (
    (stakeholder-id (var-get next-stakeholder-id))
  )
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (and (> importance-level u0) (<= importance-level u100)) ERR-INVALID-PARAMS)
    (asserts! (< stakeholder-id MAX-STAKEHOLDERS) ERR-INVALID-PARAMS)
    
    (map-set stakeholders
      { stakeholder-id: stakeholder-id }
      {
        address: address,
        name: name,
        importance-level: importance-level,
        lunch-time-preference: LUNCH-START,
        meeting-tolerance: (- u100 importance-level),
        double-booking-count: u0,
        is-active: true
      }
    )
    
    (var-set next-stakeholder-id (+ stakeholder-id u1))
    
    (ok stakeholder-id)
  )
)

(define-public (schedule-conflicting-meeting 
    (title (string-ascii 100)) 
    (start-time uint) 
    (duration uint) 
    (priority-level uint)
    (stakeholder-count uint)
    (force-lunch-conflict bool)
  )
  (let (
    (meeting-id (var-get next-meeting-id))
    (adjusted-start-time 
      (if force-lunch-conflict
        LUNCH-START
        start-time
      )
    )
    (lunch-overlap (is-lunch-time adjusted-start-time duration))
    (conflict-potential (calculate-conflict-potential priority-level stakeholder-count))
  )
    (asserts! (validate-time-slot adjusted-start-time duration) ERR-INVALID-PARAMS)
    (asserts! (and (>= priority-level PRIORITY-OPTIONAL) (<= priority-level PRIORITY-CRITICAL)) ERR-INVALID-PARAMS)
    (asserts! (> stakeholder-count u0) ERR-INVALID-PARAMS)
    
    (map-set scheduled-meetings
      { meeting-id: meeting-id }
      {
        organizer: tx-sender,
        title: title,
        start-time: adjusted-start-time,
        duration: duration,
        priority-level: priority-level,
        stakeholder-count: stakeholder-count,
        conflict-potential: conflict-potential,
        is-mandatory: (>= priority-level PRIORITY-HIGH),
        lunch-overlap: lunch-overlap
      }
    )
    
    ;; Create lunch disruption if applicable
    (if lunch-overlap
      (begin
        (map-set lunch-disruptions
          { disruption-id: (var-get next-disruption-id) }
          {
            meeting-id: meeting-id,
            affected-stakeholders: stakeholder-count,
            lunch-coverage-percentage: (/ (* duration u100) u60),
            disruption-score: (* stakeholder-count priority-level),
            recovery-time: (* duration u2),
            timestamp: stacks-block-height
          }
        )
        (var-set next-disruption-id (+ (var-get next-disruption-id) u1))
        (var-set lunch-disruption-rate (+ (var-get lunch-disruption-rate) u1))
      )
      true
    )
    
    (var-set next-meeting-id (+ meeting-id u1))
    (update-chaos-efficiency)
    
    (ok {
      meeting-id: meeting-id,
      lunch-conflict: lunch-overlap,
      conflict-potential: conflict-potential,
      chaos-contribution: (* conflict-potential u3)
    })
  )
)

(define-public (create-double-booking 
    (stakeholder-id uint) 
    (meeting-id-1 uint) 
    (meeting-id-2 uint)
  )
  (let (
    (booking-id (var-get next-booking-id))
    (stakeholder-data (unwrap! (map-get? stakeholders { stakeholder-id: stakeholder-id }) ERR-NOT-FOUND))
    (meeting-1 (unwrap! (map-get? scheduled-meetings { meeting-id: meeting-id-1 }) ERR-NOT-FOUND))
    (meeting-2 (unwrap! (map-get? scheduled-meetings { meeting-id: meeting-id-2 }) ERR-NOT-FOUND))
    (time-overlap (calculate-time-overlap (get start-time meeting-1) (get duration meeting-1)
                                         (get start-time meeting-2) (get duration meeting-2)))
    (confusion-factor (* (get importance-level stakeholder-data) 
                        (+ (get priority-level meeting-1) (get priority-level meeting-2))))
  )
    (asserts! (get is-active stakeholder-data) ERR-INVALID-PARAMS)
    (asserts! (> time-overlap u0) ERR-INVALID-PARAMS)
    
    (map-set double-booking-events
      { booking-id: booking-id }
      {
        stakeholder-id: stakeholder-id,
        meeting-id-primary: meeting-id-1,
        meeting-id-secondary: meeting-id-2,
        time-overlap-minutes: time-overlap,
        confusion-factor: confusion-factor,
        resolution-attempts: u0
      }
    )
    
    ;; Update stakeholder double-booking count
    (map-set stakeholders
      { stakeholder-id: stakeholder-id }
      (merge stakeholder-data 
        { double-booking-count: (+ (get double-booking-count stakeholder-data) u1) }
      )
    )
    
    (var-set next-booking-id (+ booking-id u1))
    (var-set total-conflicts-generated (+ (var-get total-conflicts-generated) u1))
    
    (ok {
      booking-id: booking-id,
      overlap-minutes: time-overlap,
      confusion-score: confusion-factor
    })
  )
)

(define-private (calculate-time-overlap (start1 uint) (dur1 uint) (start2 uint) (dur2 uint))
  (let (
    (end1 (+ start1 dur1))
    (end2 (+ start2 dur2))
    (overlap-start (if (> start1 start2) start1 start2))
    (overlap-end (if (< end1 end2) end1 end2))
  )
    (if (> overlap-start overlap-end)
      u0
      (- overlap-end overlap-start)
    )
  )
)

(define-public (generate-meeting-conflict 
    (meeting-id-1 uint) 
    (meeting-id-2 uint) 
    (stakeholder-id uint)
  )
  (let (
    (conflict-id (var-get next-conflict-id))
    (meeting-1 (unwrap! (map-get? scheduled-meetings { meeting-id: meeting-id-1 }) ERR-NOT-FOUND))
    (meeting-2 (unwrap! (map-get? scheduled-meetings { meeting-id: meeting-id-2 }) ERR-NOT-FOUND))
    (stakeholder-data (unwrap! (map-get? stakeholders { stakeholder-id: stakeholder-id }) ERR-NOT-FOUND))
    (conflict-type (determine-conflict-type (get priority-level meeting-1) (get priority-level meeting-2)))
    (chaos-score (calculate-chaos-score conflict-type (get importance-level stakeholder-data)))
    (resolution-difficulty (+ (* (get priority-level meeting-1) u10) 
                             (* (get priority-level meeting-2) u10)
                             (* (get importance-level stakeholder-data) u5)))
  )
    (map-set meeting-conflicts
      { conflict-id: conflict-id }
      {
        meeting-id-1: meeting-id-1,
        meeting-id-2: meeting-id-2,
        stakeholder-id: stakeholder-id,
        conflict-type: conflict-type,
        resolution-difficulty: resolution-difficulty,
        chaos-score: chaos-score,
        timestamp: stacks-block-height
      }
    )
    
    (var-set next-conflict-id (+ conflict-id u1))
    (var-set total-conflicts-generated (+ (var-get total-conflicts-generated) u1))
    (update-chaos-efficiency)
    
    (ok {
      conflict-id: conflict-id,
      conflict-type: conflict-type,
      chaos-score: chaos-score,
      difficulty: resolution-difficulty
    })
  )
)

;; Read-only Functions

(define-read-only (get-stakeholder-info (stakeholder-id uint))
  (map-get? stakeholders { stakeholder-id: stakeholder-id })
)

(define-read-only (get-meeting-info (meeting-id uint))
  (map-get? scheduled-meetings { meeting-id: meeting-id })
)

(define-read-only (get-conflict-info (conflict-id uint))
  (map-get? meeting-conflicts { conflict-id: conflict-id })
)

(define-read-only (get-lunch-disruption (disruption-id uint))
  (map-get? lunch-disruptions { disruption-id: disruption-id })
)

(define-read-only (get-double-booking-info (booking-id uint))
  (map-get? double-booking-events { booking-id: booking-id })
)

(define-read-only (get-chaos-metrics)
  {
    total-conflicts: (var-get total-conflicts-generated),
    lunch-disruptions: (var-get lunch-disruption-rate),
    chaos-efficiency: (var-get chaos-efficiency-score),
    next-meeting-id: (var-get next-meeting-id),
    next-stakeholder-id: (var-get next-stakeholder-id),
    active-disruptions: (var-get next-disruption-id)
  }
)
