;; title: startup-evaluation-and-mentorship
;; version: 1.0.0
;; summary: Healthcare Innovation Incubator - Startup Evaluation and Mentorship Contract
;; description: This contract manages comprehensive startup assessment, mentor matching,
;;              milestone tracking, and resource allocation for healthcare startups.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u400))
(define-constant ERR_NOT_FOUND (err u401))
(define-constant ERR_ALREADY_EXISTS (err u402))
(define-constant ERR_INVALID_STATUS (err u403))
(define-constant ERR_INSUFFICIENT_SCORE (err u404))
(define-constant ERR_MENTOR_UNAVAILABLE (err u405))
(define-constant ERR_INVALID_ALLOCATION (err u406))

;; Evaluation criteria weights (out of 100)
(define-constant WEIGHT_TEAM u25)
(define-constant WEIGHT_MARKET u20)
(define-constant WEIGHT_TECHNOLOGY u25)
(define-constant WEIGHT_TRACTION u15)
(define-constant WEIGHT_FINANCIALS u15)

;; Startup stages
(define-constant STAGE_IDEA u0)
(define-constant STAGE_MVP u1)
(define-constant STAGE_PILOT u2)
(define-constant STAGE_GROWTH u3)
(define-constant STAGE_SCALE u4)
(define-constant STAGE_GRADUATED u5)

;; Resource types
(define-constant RESOURCE_FUNDING u0)
(define-constant RESOURCE_WORKSPACE u1)
(define-constant RESOURCE_EQUIPMENT u2)
(define-constant RESOURCE_MENTORSHIP u3)
(define-constant RESOURCE_NETWORK u4)

;; Mentor specializations
(define-constant SPEC_CLINICAL u0)
(define-constant SPEC_REGULATORY u1)
(define-constant SPEC_BUSINESS u2)
(define-constant SPEC_TECHNICAL u3)
(define-constant SPEC_FUNDRAISING u4)

;; Data Variables
(define-data-var next-evaluation-id uint u1)
(define-data-var next-allocation-id uint u1)
(define-data-var total-startups-evaluated uint u0)
(define-data-var total-funding-allocated uint u0)
(define-data-var min-graduation-score uint u80)

;; Data Maps
;; Startup profiles and evaluation data
(define-map startup-profiles
  { startup-id: (string-ascii 64) }
  {
    company-name: (string-utf8 128),
    founder-principal: principal,
    co-founders: (list 3 principal),
    stage: uint,
    focus-area: (string-ascii 32), ;; medical-devices, pharma, digital-health, etc.
    description: (string-utf8 512),
    website: (optional (string-ascii 128)),
    incorporation-date: (optional uint),
    enrollment-date: uint,
    graduation-date: (optional uint),
    is-active: bool
  }
)

;; Comprehensive evaluation scores
(define-map startup-evaluations
  { evaluation-id: uint }
  {
    startup-id: (string-ascii 64),
    evaluator: principal,
    evaluation-date: uint,
    team-score: uint, ;; 0-100
    market-score: uint, ;; 0-100
    technology-score: uint, ;; 0-100
    traction-score: uint, ;; 0-100
    financial-score: uint, ;; 0-100
    overall-score: uint, ;; Weighted average
    feedback: (string-utf8 512),
    recommendation: (string-ascii 32), ;; accept, reject, conditional
    next-review-date: (optional uint)
  }
)

;; Mentor registry and profiles
(define-map mentors
  { mentor: principal }
  {
    name: (string-utf8 64),
    specializations: (list 5 uint),
    experience-years: uint,
    max-mentees: uint,
    current-mentees: uint,
    success-rate: uint, ;; Percentage of successful mentees
    hourly-rate: uint, ;; In STX
    availability: bool,
    bio: (string-utf8 256),
    linkedin: (optional (string-ascii 128))
  }
)

;; Mentorship relationships
(define-map mentorships
  { startup-id: (string-ascii 64), mentor: principal }
  {
    start-date: uint,
    end-date: (optional uint),
    specialization-focus: uint,
    meeting-frequency: uint, ;; meetings per month
    total-sessions: uint,
    satisfaction-score: (optional uint), ;; 1-10
    status: uint, ;; active, completed, paused
    mentee-feedback: (optional (string-utf8 256))
  }
)

;; Resource allocation tracking
(define-map resource-allocations
  { allocation-id: uint }
  {
    startup-id: (string-ascii 64),
    resource-type: uint,
    amount: uint, ;; Amount or value in STX
    allocation-date: uint,
    expiry-date: (optional uint),
    utilized-amount: uint,
    approval-required: bool,
    approved-by: (optional principal),
    conditions: (optional (string-utf8 256))
  }
)

;; Milestone and progress tracking
(define-map startup-milestones
  { startup-id: (string-ascii 64), milestone-type: (string-ascii 32) }
  {
    description: (string-utf8 256),
    target-date: uint,
    completion-date: (optional uint),
    completion-evidence: (optional (buff 32)),
    reward-amount: uint,
    is-completed: bool,
    validator: (optional principal)
  }
)

;; Incubator program cohorts
(define-map cohorts
  { cohort-id: (string-ascii 32) }
  {
    cohort-name: (string-utf8 64),
    start-date: uint,
    duration-weeks: uint,
    max-participants: uint,
    current-participants: uint,
    focus-theme: (string-ascii 32),
    lead-mentor: principal,
    graduation-criteria: uint, ;; minimum score
    is-active: bool
  }
)

;; Authorized evaluators
(define-map evaluators
  { evaluator: principal }
  {
    name: (string-utf8 64),
    role: (string-ascii 32),
    specialization: (string-ascii 32),
    evaluation-authority: uint, ;; Level of authority
    evaluations-conducted: uint,
    average-score-given: uint,
    is-active: bool
  }
)

;; Private Functions

;; Calculate weighted overall score
(define-private (calculate-overall-score (team uint) (market uint) (technology uint) (traction uint) (financial uint))
  (+ 
    (* team WEIGHT_TEAM)
    (+ 
      (* market WEIGHT_MARKET)
      (+ 
        (* technology WEIGHT_TECHNOLOGY)
        (+ 
          (* traction WEIGHT_TRACTION)
          (* financial WEIGHT_FINANCIALS)
        )
      )
    )
  )
)

;; Verify evaluator permissions
(define-private (verify-evaluator-permissions (evaluator principal) (required-authority uint))
  (let ((evaluator-info (map-get? evaluators { evaluator: evaluator })))
    (match evaluator-info
      info (and 
             (get is-active info)
             (>= (get evaluation-authority info) required-authority))
      false
    )
  )
)

;; Check mentor availability
(define-private (check-mentor-availability (mentor principal))
  (let ((mentor-info (map-get? mentors { mentor: mentor })))
    (match mentor-info
      info (and 
             (get availability info)
             (< (get current-mentees info) (get max-mentees info)))
      false
    )
  )
)

;; Determine recommended stage progression
(define-private (get-next-stage (current-stage uint) (overall-score uint))
  (if (>= overall-score u75)
    (if (< current-stage STAGE_GRADUATED) (+ current-stage u1) current-stage)
    current-stage
  )
)

;; Calculate funding eligibility based on score and stage
(define-private (calculate-funding-eligibility (overall-score uint) (stage uint))
  (if (is-eq stage STAGE_IDEA)
    (if (>= overall-score u60) u10000 u0) ;; $10k seed
    (if (is-eq stage STAGE_MVP)
      (if (>= overall-score u70) u50000 u0) ;; $50k growth
      (if (is-eq stage STAGE_PILOT)
        (if (>= overall-score u80) u100000 u0) ;; $100k expansion
        (if (is-eq stage STAGE_GROWTH)
          (if (>= overall-score u85) u250000 u0) ;; $250k scale
          u0 ;; No funding for other stages
        )
      )
    )
  )
)

;; Public Functions

;; Register startup for evaluation
(define-public (register-startup-for-evaluation
    (startup-id (string-ascii 64))
    (company-name (string-utf8 128))
    (founder-principal principal)
    (co-founders (list 3 principal))
    (focus-area (string-ascii 32))
    (description (string-utf8 512))
    (website (optional (string-ascii 128)))
  )
  (begin
    (asserts! (is-none (map-get? startup-profiles { startup-id: startup-id })) ERR_ALREADY_EXISTS)
    
    (map-set startup-profiles
      { startup-id: startup-id }
      {
        company-name: company-name,
        founder-principal: founder-principal,
        co-founders: co-founders,
        stage: STAGE_IDEA,
        focus-area: focus-area,
        description: description,
        website: website,
        incorporation-date: none,
        enrollment-date: block-height,
        graduation-date: none,
        is-active: true
      }
    )
    
    (var-set total-startups-evaluated (+ (var-get total-startups-evaluated) u1))
    (ok true)
  )
)

;; Conduct comprehensive startup evaluation
(define-public (evaluate-startup
    (startup-id (string-ascii 64))
    (team-score uint)
    (market-score uint)
    (technology-score uint)
    (traction-score uint)
    (financial-score uint)
    (feedback (string-utf8 512))
    (recommendation (string-ascii 32))
  )
  (let (
    (startup-info (unwrap! (map-get? startup-profiles { startup-id: startup-id }) ERR_NOT_FOUND))
    (evaluation-id (var-get next-evaluation-id))
    (overall-score (/ (calculate-overall-score team-score market-score technology-score traction-score financial-score) u100))
  )
    (asserts! (verify-evaluator-permissions tx-sender u1) ERR_UNAUTHORIZED)
    (asserts! (and (<= team-score u100) (<= market-score u100) (<= technology-score u100) (<= traction-score u100) (<= financial-score u100)) ERR_INVALID_STATUS)
    
    ;; Record evaluation
    (map-set startup-evaluations
      { evaluation-id: evaluation-id }
      {
        startup-id: startup-id,
        evaluator: tx-sender,
        evaluation-date: block-height,
        team-score: team-score,
        market-score: market-score,
        technology-score: technology-score,
        traction-score: traction-score,
        financial-score: financial-score,
        overall-score: overall-score,
        feedback: feedback,
        recommendation: recommendation,
        next-review-date: (some (+ block-height u2160)) ;; ~30 days
      }
    )
    
    ;; Update evaluator statistics
    (match (map-get? evaluators { evaluator: tx-sender })
      evaluator-info (map-set evaluators
                       { evaluator: tx-sender }
                       (merge evaluator-info {
                         evaluations-conducted: (+ (get evaluations-conducted evaluator-info) u1)
                       }))
      true
    )
    
    (var-set next-evaluation-id (+ evaluation-id u1))
    (ok evaluation-id)
  )
)

;; Assign mentor to startup
(define-public (assign-mentor
    (startup-id (string-ascii 64))
    (mentor principal)
    (specialization-focus uint)
    (meeting-frequency uint)
  )
  (let ((startup-info (unwrap! (map-get? startup-profiles { startup-id: startup-id }) ERR_NOT_FOUND)))
    (asserts! (verify-evaluator-permissions tx-sender u2) ERR_UNAUTHORIZED)
    (asserts! (check-mentor-availability mentor) ERR_MENTOR_UNAVAILABLE)
    
    ;; Create mentorship relationship
    (map-set mentorships
      { startup-id: startup-id, mentor: mentor }
      {
        start-date: block-height,
        end-date: none,
        specialization-focus: specialization-focus,
        meeting-frequency: meeting-frequency,
        total-sessions: u0,
        satisfaction-score: none,
        status: u1, ;; active
        mentee-feedback: none
      }
    )
    
    ;; Update mentor's current mentees count
    (match (map-get? mentors { mentor: mentor })
      mentor-info (map-set mentors
                    { mentor: mentor }
                    (merge mentor-info {
                      current-mentees: (+ (get current-mentees mentor-info) u1)
                    }))
      true
    )
    (ok true)
  )
)

;; Allocate resources to startup
(define-public (allocate-resources
    (startup-id (string-ascii 64))
    (resource-type uint)
    (amount uint)
    (expiry-date (optional uint))
    (conditions (optional (string-utf8 256)))
  )
  (let (
    (startup-info (unwrap! (map-get? startup-profiles { startup-id: startup-id }) ERR_NOT_FOUND))
    (allocation-id (var-get next-allocation-id))
  )
    (asserts! (verify-evaluator-permissions tx-sender u3) ERR_UNAUTHORIZED)
    (asserts! (<= resource-type RESOURCE_NETWORK) ERR_INVALID_STATUS)
    
    ;; Create resource allocation
    (map-set resource-allocations
      { allocation-id: allocation-id }
      {
        startup-id: startup-id,
        resource-type: resource-type,
        amount: amount,
        allocation-date: block-height,
        expiry-date: expiry-date,
        utilized-amount: u0,
        approval-required: (>= amount u50000), ;; Require approval for large amounts
        approved-by: (if (>= amount u50000) none (some tx-sender)),
        conditions: conditions
      }
    )
    
    ;; Update total funding allocated if it's funding
    (if (is-eq resource-type RESOURCE_FUNDING)
      (var-set total-funding-allocated (+ (var-get total-funding-allocated) amount))
      true
    )
    
    (var-set next-allocation-id (+ allocation-id u1))
    (ok allocation-id)
  )
)

;; Update milestone progress
(define-public (update-milestone
    (startup-id (string-ascii 64))
    (milestone-type (string-ascii 32))
    (description (string-utf8 256))
    (target-date uint)
    (reward-amount uint)
  )
  (let ((startup-info (unwrap! (map-get? startup-profiles { startup-id: startup-id }) ERR_NOT_FOUND)))
    (asserts! (verify-evaluator-permissions tx-sender u1) ERR_UNAUTHORIZED)
    
    (map-set startup-milestones
      { startup-id: startup-id, milestone-type: milestone-type }
      {
        description: description,
        target-date: target-date,
        completion-date: none,
        completion-evidence: none,
        reward-amount: reward-amount,
        is-completed: false,
        validator: none
      }
    )
    (ok true)
  )
)

;; Graduate startup from incubator
(define-public (graduate-startup
    (startup-id (string-ascii 64))
    (final-evaluation-score uint)
  )
  (let ((startup-info (unwrap! (map-get? startup-profiles { startup-id: startup-id }) ERR_NOT_FOUND)))
    (asserts! (verify-evaluator-permissions tx-sender u4) ERR_UNAUTHORIZED)
    (asserts! (>= final-evaluation-score (var-get min-graduation-score)) ERR_INSUFFICIENT_SCORE)
    
    ;; Update startup to graduated status
    (map-set startup-profiles
      { startup-id: startup-id }
      (merge startup-info {
        stage: STAGE_GRADUATED,
        graduation-date: (some block-height),
        is-active: false
      })
    )
    (ok true)
  )
)

;; Register mentor
(define-public (register-mentor
    (mentor principal)
    (name (string-utf8 64))
    (specializations (list 5 uint))
    (experience-years uint)
    (max-mentees uint)
    (hourly-rate uint)
    (bio (string-utf8 256))
  )
  (begin
    (asserts! (verify-evaluator-permissions tx-sender u3) ERR_UNAUTHORIZED)
    
    (map-set mentors
      { mentor: mentor }
      {
        name: name,
        specializations: specializations,
        experience-years: experience-years,
        max-mentees: max-mentees,
        current-mentees: u0,
        success-rate: u100, ;; Starting at 100%
        hourly-rate: hourly-rate,
        availability: true,
        bio: bio,
        linkedin: none
      }
    )
    (ok true)
  )
)

;; Authorize evaluator
(define-public (authorize-evaluator
    (evaluator principal)
    (name (string-utf8 64))
    (role (string-ascii 32))
    (specialization (string-ascii 32))
    (evaluation-authority uint)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set evaluators
      { evaluator: evaluator }
      {
        name: name,
        role: role,
        specialization: specialization,
        evaluation-authority: evaluation-authority,
        evaluations-conducted: u0,
        average-score-given: u0,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get startup profile
(define-read-only (get-startup-profile (startup-id (string-ascii 64)))
  (map-get? startup-profiles { startup-id: startup-id })
)

;; Get latest evaluation
(define-read-only (get-evaluation (evaluation-id uint))
  (map-get? startup-evaluations { evaluation-id: evaluation-id })
)

;; Get mentor information
(define-read-only (get-mentor-info (mentor principal))
  (map-get? mentors { mentor: mentor })
)

;; Get mentorship relationship
(define-read-only (get-mentorship (startup-id (string-ascii 64)) (mentor principal))
  (map-get? mentorships { startup-id: startup-id, mentor: mentor })
)

;; Get resource allocation
(define-read-only (get-resource-allocation (allocation-id uint))
  (map-get? resource-allocations { allocation-id: allocation-id })
)

;; Get milestone information
(define-read-only (get-milestone (startup-id (string-ascii 64)) (milestone-type (string-ascii 32)))
  (map-get? startup-milestones { startup-id: startup-id, milestone-type: milestone-type })
)

;; Calculate funding eligibility
(define-read-only (get-funding-eligibility (startup-id (string-ascii 64)) (overall-score uint))
  (let ((startup-info (map-get? startup-profiles { startup-id: startup-id })))
    (match startup-info
      info (calculate-funding-eligibility overall-score (get stage info))
      u0
    )
  )
)

;; Get total statistics
(define-read-only (get-incubator-stats)
  {
    total-startups: (var-get total-startups-evaluated),
    total-funding-allocated: (var-get total-funding-allocated),
    min-graduation-score: (var-get min-graduation-score)
  }
)
