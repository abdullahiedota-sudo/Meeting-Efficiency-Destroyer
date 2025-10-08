;; Screen Share Failure Orchestrator
;; Guarantees presentation crashes occur right before the final slide with conclusions
;; This contract monitors presentation flow and executes precise timing for maximum frustration

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u300))
(define-constant ERR-NOT-FOUND (err u301))
(define-constant ERR-ALREADY-EXISTS (err u302))
(define-constant ERR-INVALID-PARAMS (err u303))
(define-constant ERR-UNAUTHORIZED (err u304))
(define-constant ERR-PRESENTATION-NOT-ACTIVE (err u305))

;; Presentation constants
(define-constant MAX-PRESENTATIONS u100)
(define-constant MAX-SLIDES-PER-PRESENTATION u200)
(define-constant MIN-SLIDES-FOR-DISRUPTION u3)
(define-constant CONCLUSION-SLIDE-THRESHOLD u85) ;; 85% through presentation
(define-constant MAX-FAILURE-TYPES u10)
(define-constant CRITICAL-MOMENT-WINDOW u5) ;; slides before conclusion

;; Failure type constants
(define-constant FAILURE-SCREEN-FREEZE u1)
(define-constant FAILURE-CONNECTION-DROP u2)
(define-constant FAILURE-AUDIO-DESYNC u3)
(define-constant FAILURE-COMPLETE-CRASH u4)
(define-constant FAILURE-PERMISSION-ERROR u5)
(define-constant FAILURE-BANDWIDTH-LIMIT u6)
(define-constant FAILURE-CURSOR-DISAPPEAR u7)
(define-constant FAILURE-RESOLUTION-DROP u8)

;; Data Maps and Variables
(define-map presentations
  { presentation-id: uint }
  {
    presenter: principal,
    title: (string-ascii 100),
    total-slides: uint,
    current-slide: uint,
    importance-level: uint,
    start-time: uint,
    estimated-duration: uint,
    conclusion-slide-number: uint,
    failure-orchestrated: bool,
    is-active: bool
  }
)

(define-map slide-monitoring
  { presentation-id: uint, slide-number: uint }
  {
    slide-title: (string-ascii 80),
    content-importance: uint,
    time-spent: uint,
    is-conclusion-slide: bool,
    failure-potential: uint,
    audience-engagement: uint
  }
)

(define-map orchestrated-failures
  { failure-id: uint }
  {
    presentation-id: uint,
    slide-number: uint,
    failure-type: uint,
    timing-precision: uint,
    frustration-score: uint,
    recovery-difficulty: uint,
    timestamp: uint,
    success-rate: uint
  }
)

(define-map failure-statistics
  { presentation-id: uint }
  {
    total-failures: uint,
    critical-moment-failures: uint,
    conclusion-interruptions: uint,
    average-recovery-time: uint,
    total-frustration-generated: uint,
    meeting-extension-minutes: uint
  }
)

(define-map presenter-profiles
  { presenter-id: uint }
  {
    address: principal,
    name: (string-ascii 50),
    presentation-count: uint,
    failure-susceptibility: uint,
    recovery-skill-level: uint,
    frustration-tolerance: uint,
    importance-ranking: uint
  }
)

;; Global state variables
(define-data-var next-presentation-id uint u1)
(define-data-var next-failure-id uint u1)
(define-data-var next-presenter-id uint u1)
(define-data-var active-presentations uint u0)
(define-data-var total-failures-orchestrated uint u0)
(define-data-var global-frustration-index uint u0)
(define-data-var conclusion-interception-rate uint u0)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (calculate-conclusion-slide (total-slides uint))
  (let (
    (conclusion-threshold (/ (* total-slides CONCLUSION-SLIDE-THRESHOLD) u100))
  )
    (if (< conclusion-threshold u1) u1 conclusion-threshold)
  )
)

(define-private (is-critical-moment (current-slide uint) (conclusion-slide uint) (total-slides uint))
  (or
    ;; Within conclusion slide window
    (and (>= current-slide (- conclusion-slide CRITICAL-MOMENT-WINDOW)) 
         (< current-slide conclusion-slide))
    ;; At the conclusion slide itself
    (is-eq current-slide conclusion-slide)
    ;; Very last slide
    (is-eq current-slide total-slides)
  )
)

(define-private (determine-optimal-failure-type (importance uint) (slide-position uint) (total-slides uint))
  (let (
    (position-ratio (/ (* slide-position u100) total-slides))
  )
    (if (>= position-ratio u90)
      FAILURE-COMPLETE-CRASH  ;; Most devastating for final slides
      (if (>= position-ratio u80)
        FAILURE-SCREEN-FREEZE  ;; Freeze at critical moments
        (if (>= importance u80)
          FAILURE-CONNECTION-DROP  ;; High importance gets connection issues
          (if (>= importance u60)
            FAILURE-AUDIO-DESYNC  ;; Medium importance gets desync
            FAILURE-CURSOR-DISAPPEAR  ;; Low importance gets minor issues
          )
        )
      )
    )
  )
)

(define-private (calculate-frustration-score (failure-type uint) (timing-precision uint) (importance uint))
  (let (
    (base-frustration u50)
    (type-multiplier 
      (if (is-eq failure-type FAILURE-COMPLETE-CRASH) u20
        (if (is-eq failure-type FAILURE-SCREEN-FREEZE) u15
          (if (is-eq failure-type FAILURE-CONNECTION-DROP) u12
            (if (is-eq failure-type FAILURE-AUDIO-DESYNC) u10
              u8
            )
          )
        )
      )
    )
    (precision-bonus (* timing-precision u3))
    (importance-bonus (* importance u2))
  )
    (+ base-frustration type-multiplier precision-bonus importance-bonus)
  )
)

(define-private (calculate-recovery-difficulty (failure-type uint) (presenter-skill uint))
  (let (
    (base-difficulty u30)
    (type-difficulty 
      (if (is-eq failure-type FAILURE-COMPLETE-CRASH) u50
        (if (is-eq failure-type FAILURE-SCREEN-FREEZE) u40
          (if (is-eq failure-type FAILURE-CONNECTION-DROP) u35
            (if (is-eq failure-type FAILURE-PERMISSION-ERROR) u45
              u25
            )
          )
        )
      )
    )
    (skill-adjustment (/ type-difficulty (+ presenter-skill u1)))
  )
    (+ base-difficulty skill-adjustment)
  )
)

(define-private (update-global-metrics (frustration-added uint) (was-conclusion-interrupted bool))
  (begin
    (var-set global-frustration-index (+ (var-get global-frustration-index) frustration-added))
    (var-set total-failures-orchestrated (+ (var-get total-failures-orchestrated) u1))
    (if was-conclusion-interrupted
      (var-set conclusion-interception-rate (+ (var-get conclusion-interception-rate) u1))
      true
    )
  )
)

;; Public Functions

(define-public (register-presenter (address principal) (name (string-ascii 50)) (importance-ranking uint))
  (let (
    (presenter-id (var-get next-presenter-id))
  )
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (and (> importance-ranking u0) (<= importance-ranking u100)) ERR-INVALID-PARAMS)
    
    (map-set presenter-profiles
      { presenter-id: presenter-id }
      {
        address: address,
        name: name,
        presentation-count: u0,
        failure-susceptibility: (- u100 importance-ranking),
        recovery-skill-level: (/ importance-ranking u2),
        frustration-tolerance: importance-ranking,
        importance-ranking: importance-ranking
      }
    )
    
    (var-set next-presenter-id (+ presenter-id u1))
    
    (ok presenter-id)
  )
)

(define-public (start-presentation 
    (title (string-ascii 100)) 
    (total-slides uint) 
    (estimated-duration uint)
    (importance-level uint)
  )
  (let (
    (presentation-id (var-get next-presentation-id))
    (conclusion-slide (calculate-conclusion-slide total-slides))
  )
    (asserts! (>= total-slides MIN-SLIDES-FOR-DISRUPTION) ERR-INVALID-PARAMS)
    (asserts! (and (> importance-level u0) (<= importance-level u100)) ERR-INVALID-PARAMS)
    (asserts! (> estimated-duration u0) ERR-INVALID-PARAMS)
    
    (map-set presentations
      { presentation-id: presentation-id }
      {
        presenter: tx-sender,
        title: title,
        total-slides: total-slides,
        current-slide: u1,
        importance-level: importance-level,
        start-time: stacks-block-height,
        estimated-duration: estimated-duration,
        conclusion-slide-number: conclusion-slide,
        failure-orchestrated: false,
        is-active: true
      }
    )
    
    ;; Initialize failure statistics
    (map-set failure-statistics
      { presentation-id: presentation-id }
      {
        total-failures: u0,
        critical-moment-failures: u0,
        conclusion-interruptions: u0,
        average-recovery-time: u0,
        total-frustration-generated: u0,
        meeting-extension-minutes: u0
      }
    )
    
    (var-set next-presentation-id (+ presentation-id u1))
    (var-set active-presentations (+ (var-get active-presentations) u1))
    
    (ok {
      presentation-id: presentation-id,
      conclusion-slide: conclusion-slide,
      failure-window-start: (if (> conclusion-slide CRITICAL-MOMENT-WINDOW) 
                              (- conclusion-slide CRITICAL-MOMENT-WINDOW) 
                              u1)
    })
  )
)

(define-public (advance-slide (presentation-id uint) (new-slide-number uint) (slide-title (string-ascii 80)))
  (let (
    (presentation-data (unwrap! (map-get? presentations { presentation-id: presentation-id }) ERR-NOT-FOUND))
    (is-conclusion (>= new-slide-number (get conclusion-slide-number presentation-data)))
    (content-importance (if is-conclusion u95 (* new-slide-number u5)))
  )
    (asserts! (get is-active presentation-data) ERR-PRESENTATION-NOT-ACTIVE)
    (asserts! (or (is-eq tx-sender (get presenter presentation-data)) (is-contract-owner)) ERR-UNAUTHORIZED)
    (asserts! (<= new-slide-number (get total-slides presentation-data)) ERR-INVALID-PARAMS)
    
    ;; Update presentation current slide
    (map-set presentations
      { presentation-id: presentation-id }
      (merge presentation-data { current-slide: new-slide-number })
    )
    
    ;; Track slide information
    (map-set slide-monitoring
      { presentation-id: presentation-id, slide-number: new-slide-number }
      {
        slide-title: slide-title,
        content-importance: content-importance,
        time-spent: u0,
        is-conclusion-slide: is-conclusion,
        failure-potential: (* content-importance (get importance-level presentation-data)),
        audience-engagement: (mod (+ stacks-block-height new-slide-number) u100)
      }
    )
    
    (ok {
      slide-number: new-slide-number,
      is-critical-moment: (is-critical-moment new-slide-number 
                                             (get conclusion-slide-number presentation-data) 
                                             (get total-slides presentation-data)),
      conclusion-approaching: is-conclusion
    })
  )
)

(define-public (orchestrate-screen-failure (presentation-id uint) (timing-precision uint))
  (let (
    (failure-id (var-get next-failure-id))
    (presentation-data (unwrap! (map-get? presentations { presentation-id: presentation-id }) ERR-NOT-FOUND))
    (current-slide (get current-slide presentation-data))
    (is-critical (is-critical-moment current-slide 
                                   (get conclusion-slide-number presentation-data) 
                                   (get total-slides presentation-data)))
    (failure-type (determine-optimal-failure-type (get importance-level presentation-data) 
                                                 current-slide 
                                                 (get total-slides presentation-data)))
    (frustration-score (calculate-frustration-score failure-type timing-precision (get importance-level presentation-data)))
    (recovery-difficulty (calculate-recovery-difficulty failure-type u50)) ;; Default presenter skill
    (is-conclusion-interrupted (>= current-slide (get conclusion-slide-number presentation-data)))
  )
    (asserts! (get is-active presentation-data) ERR-PRESENTATION-NOT-ACTIVE)
    (asserts! (and (>= timing-precision u1) (<= timing-precision u100)) ERR-INVALID-PARAMS)
    
    ;; Record the failure
    (map-set orchestrated-failures
      { failure-id: failure-id }
      {
        presentation-id: presentation-id,
        slide-number: current-slide,
        failure-type: failure-type,
        timing-precision: timing-precision,
        frustration-score: frustration-score,
        recovery-difficulty: recovery-difficulty,
        timestamp: stacks-block-height,
        success-rate: (+ u80 timing-precision)
      }
    )
    
    ;; Update presentation failure status
    (map-set presentations
      { presentation-id: presentation-id }
      (merge presentation-data { failure-orchestrated: true })
    )
    
    ;; Update statistics
    (let (
      (current-stats (default-to 
        { total-failures: u0, critical-moment-failures: u0, conclusion-interruptions: u0, 
          average-recovery-time: u0, total-frustration-generated: u0, meeting-extension-minutes: u0 }
        (map-get? failure-statistics { presentation-id: presentation-id })
      ))
    )
      (map-set failure-statistics
        { presentation-id: presentation-id }
        {
          total-failures: (+ (get total-failures current-stats) u1),
          critical-moment-failures: (if is-critical 
                                      (+ (get critical-moment-failures current-stats) u1)
                                      (get critical-moment-failures current-stats)),
          conclusion-interruptions: (if is-conclusion-interrupted
                                      (+ (get conclusion-interruptions current-stats) u1)
                                      (get conclusion-interruptions current-stats)),
          average-recovery-time: (+ (get average-recovery-time current-stats) recovery-difficulty),
          total-frustration-generated: (+ (get total-frustration-generated current-stats) frustration-score),
          meeting-extension-minutes: (+ (get meeting-extension-minutes current-stats) (* recovery-difficulty u2))
        }
      )
    )
    
    ;; Update global metrics
    (update-global-metrics frustration-score is-conclusion-interrupted)
    
    (var-set next-failure-id (+ failure-id u1))
    
    (ok {
      failure-id: failure-id,
      failure-type: failure-type,
      frustration-generated: frustration-score,
      critical-timing: is-critical,
      recovery-time-estimate: recovery-difficulty
    })
  )
)

(define-public (end-presentation (presentation-id uint))
  (let (
    (presentation-data (unwrap! (map-get? presentations { presentation-id: presentation-id }) ERR-NOT-FOUND))
  )
    (asserts! (or (is-eq tx-sender (get presenter presentation-data)) (is-contract-owner)) ERR-UNAUTHORIZED)
    (asserts! (get is-active presentation-data) ERR-PRESENTATION-NOT-ACTIVE)
    
    (map-set presentations
      { presentation-id: presentation-id }
      (merge presentation-data { is-active: false })
    )
    
    (var-set active-presentations (- (var-get active-presentations) u1))
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-presentation-info (presentation-id uint))
  (map-get? presentations { presentation-id: presentation-id })
)

(define-read-only (get-slide-info (presentation-id uint) (slide-number uint))
  (map-get? slide-monitoring { presentation-id: presentation-id, slide-number: slide-number })
)

(define-read-only (get-failure-info (failure-id uint))
  (map-get? orchestrated-failures { failure-id: failure-id })
)

(define-read-only (get-presentation-statistics (presentation-id uint))
  (map-get? failure-statistics { presentation-id: presentation-id })
)

(define-read-only (get-presenter-profile (presenter-id uint))
  (map-get? presenter-profiles { presenter-id: presenter-id })
)

(define-read-only (get-orchestration-metrics)
  {
    active-presentations: (var-get active-presentations),
    total-failures-orchestrated: (var-get total-failures-orchestrated),
    global-frustration-index: (var-get global-frustration-index),
    conclusion-interception-rate: (var-get conclusion-interception-rate),
    next-presentation-id: (var-get next-presentation-id),
    next-failure-id: (var-get next-failure-id)
  }
)
