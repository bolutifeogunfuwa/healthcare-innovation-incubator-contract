;; Startup Evaluation and Mentorship Smart Contract
;; Healthcare Innovation Incubator System  
;; Facilitates startup assessment, scoring, and mentorship program coordination

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INSUFFICIENT_FUNDS (err u402))
(define-constant ERR_EVALUATION_COMPLETE (err u423))

;; Evaluation status constants
(define-constant STATUS_PENDING u1)
(define-constant STATUS_IN_PROGRESS u2)
(define-constant STATUS_COMPLETED u3)
(define-constant STATUS_APPROVED u4)
(define-constant STATUS_REJECTED u5)

;; Mentorship status constants
(define-constant MENTORSHIP_REQUESTED u1)
(define-constant MENTORSHIP_MATCHED u2)
(define-constant MENTORSHIP_ACTIVE u3)
(define-constant MENTORSHIP_COMPLETED u4)
(define-constant MENTORSHIP_CANCELLED u5)

;; Data Variables
(define-data-var next-startup-id uint u1)
(define-data-var next-mentor-id uint u1)
(define-data-var next-evaluation-id uint u1)
(define-data-var total-startups uint u0)
(define-data-var total-mentors uint u0)
(define-data-var active-mentorships uint u0)

;; Data Maps
(define-map startup-profiles
  uint ;; startup-id
  {
    founder: principal,
    company-name: (string-ascii 100),
    description: (string-ascii 500),
    industry-focus: (string-ascii 100),
    stage: (string-ascii 50),
    funding-raised: uint,
    team-size: uint,
    registration-date: uint,
    website: (string-ascii 200),
    contact-email: (string-ascii 100),
    verification-status: bool,
    overall-score: uint,
    evaluation-count: uint
  }
)

(define-map mentor-profiles
  uint ;; mentor-id
  {
    mentor: principal,
    name: (string-ascii 100),
    expertise-areas: (string-ascii 200),
    experience-years: uint,
    previous-companies: (string-ascii 300),
    mentorship-capacity: uint,
    current-mentees: uint,
    success-rate: uint,
    hourly-rate: uint,
    availability: bool,
    registration-date: uint,
    total-sessions: uint,
    rating: uint
  }
)

(define-map startup-evaluations
  uint ;; evaluation-id
  {
    startup-id: uint,
    evaluator: principal,
    evaluation-date: uint,
    market-potential: uint,
    team-quality: uint,
    product-innovation: uint,
    financial-health: uint,
    scalability: uint,
    regulatory-compliance: uint,
    overall-score: uint,
    recommendations: (string-ascii 1000),
    funding-recommendation: uint,
    status: uint,
    follow-up-required: bool
  }
)

(define-map mentorship-relationships
  { mentor-id: uint, startup-id: uint }
  {
    start-date: uint,
    planned-duration: uint,
    status: uint,
    sessions-completed: uint,
    progress-rating: uint,
    mentor-feedback: (string-ascii 500),
    startup-feedback: (string-ascii 500),
    goals: (string-ascii 1000),
    achievements: (string-ascii 1000),
    next-session-date: (optional uint)
  }
)

(define-map evaluation-criteria
  (string-ascii 50) ;; criteria-name
  {
    weight: uint,
    max-score: uint,
    description: (string-ascii 300),
    active: bool
  }
)

(define-map funding-allocations
  uint ;; allocation-id
  {
    startup-id: uint,
    amount: uint,
    allocation-date: uint,
    funding-type: (string-ascii 50),
    conditions: (string-ascii 500),
    disbursed: bool,
    milestone-requirements: (string-ascii 1000),
    allocated-by: principal
  }
)

;; Private Functions
(define-private (calculate-overall-score
  (market-potential uint)
  (team-quality uint)
  (product-innovation uint)
  (financial-health uint)
  (scalability uint)
  (regulatory-compliance uint)
)
  (let (
    (weighted-score (+ (* market-potential u20)
                      (* team-quality u25)
                      (* product-innovation u20)
                      (* financial-health u15)
                      (* scalability u15)
                      (* regulatory-compliance u5)))
  )
    (/ weighted-score u100)
  )
)

(define-private (is-mentor-available (mentor-id uint))
  (match (map-get? mentor-profiles mentor-id)
    mentor-profile
      (and (get availability mentor-profile)
           (< (get current-mentees mentor-profile) (get mentorship-capacity mentor-profile)))
    false
  )
)

(define-private (validate-evaluation-scores
  (market-potential uint)
  (team-quality uint)
  (product-innovation uint)
  (financial-health uint)
  (scalability uint)
  (regulatory-compliance uint)
)
  (and (<= market-potential u100)
       (<= team-quality u100)
       (<= product-innovation u100)
       (<= financial-health u100)
       (<= scalability u100)
       (<= regulatory-compliance u100)
       (> market-potential u0)
       (> team-quality u0)
       (> product-innovation u0))
)

;; Public Functions
(define-public (register-startup
  (company-name (string-ascii 100))
  (description (string-ascii 500))
  (industry-focus (string-ascii 100))
  (stage (string-ascii 50))
  (team-size uint)
  (website (string-ascii 200))
  (contact-email (string-ascii 100))
)
  (let (
    (startup-id (var-get next-startup-id))
  )
    (asserts! (> (len company-name) u0) ERR_INVALID_INPUT)
    (asserts! (> (len description) u0) ERR_INVALID_INPUT)
    (asserts! (> team-size u0) ERR_INVALID_INPUT)
    
    (map-set startup-profiles
      startup-id
      {
        founder: tx-sender,
        company-name: company-name,
        description: description,
        industry-focus: industry-focus,
        stage: stage,
        funding-raised: u0,
        team-size: team-size,
        registration-date: block-height,
        website: website,
        contact-email: contact-email,
        verification-status: false,
        overall-score: u0,
        evaluation-count: u0
      }
    )
    
    (var-set next-startup-id (+ startup-id u1))
    (var-set total-startups (+ (var-get total-startups) u1))
    
    (ok startup-id)
  )
)

(define-public (register-mentor
  (name (string-ascii 100))
  (expertise-areas (string-ascii 200))
  (experience-years uint)
  (previous-companies (string-ascii 300))
  (mentorship-capacity uint)
  (hourly-rate uint)
)
  (let (
    (mentor-id (var-get next-mentor-id))
  )
    (asserts! (> (len name) u0) ERR_INVALID_INPUT)
    (asserts! (> experience-years u0) ERR_INVALID_INPUT)
    (asserts! (and (> mentorship-capacity u0) (<= mentorship-capacity u10)) ERR_INVALID_INPUT)
    
    (map-set mentor-profiles
      mentor-id
      {
        mentor: tx-sender,
        name: name,
        expertise-areas: expertise-areas,
        experience-years: experience-years,
        previous-companies: previous-companies,
        mentorship-capacity: mentorship-capacity,
        current-mentees: u0,
        success-rate: u0,
        hourly-rate: hourly-rate,
        availability: true,
        registration-date: block-height,
        total-sessions: u0,
        rating: u0
      }
    )
    
    (var-set next-mentor-id (+ mentor-id u1))
    (var-set total-mentors (+ (var-get total-mentors) u1))
    
    (ok mentor-id)
  )
)

(define-public (submit-startup-evaluation
  (startup-id uint)
  (market-potential uint)
  (team-quality uint)
  (product-innovation uint)
  (financial-health uint)
  (scalability uint)
  (regulatory-compliance uint)
  (recommendations (string-ascii 1000))
  (funding-recommendation uint)
)
  (let (
    (evaluation-id (var-get next-evaluation-id))
    (startup (unwrap! (map-get? startup-profiles startup-id) ERR_NOT_FOUND))
  )
    (asserts! (validate-evaluation-scores market-potential team-quality product-innovation 
                                        financial-health scalability regulatory-compliance) 
              ERR_INVALID_INPUT)
    (asserts! (<= funding-recommendation u1000000) ERR_INVALID_INPUT) ;; Max 1M funding
    
    (let (
      (overall-score (calculate-overall-score market-potential team-quality product-innovation
                                            financial-health scalability regulatory-compliance))
    )
      (map-set startup-evaluations
        evaluation-id
        {
          startup-id: startup-id,
          evaluator: tx-sender,
          evaluation-date: block-height,
          market-potential: market-potential,
          team-quality: team-quality,
          product-innovation: product-innovation,
          financial-health: financial-health,
          scalability: scalability,
          regulatory-compliance: regulatory-compliance,
          overall-score: overall-score,
          recommendations: recommendations,
          funding-recommendation: funding-recommendation,
          status: STATUS_COMPLETED,
          follow-up-required: (< overall-score u70)
        }
      )
      
      ;; Update startup overall score
      (map-set startup-profiles
        startup-id
        (merge startup {
          overall-score: overall-score,
          evaluation-count: (+ (get evaluation-count startup) u1)
        })
      )
      
      (var-set next-evaluation-id (+ evaluation-id u1))
      
      (ok evaluation-id)
    )
  )
)

(define-public (request-mentorship (startup-id uint) (mentor-id uint) (goals (string-ascii 1000)))
  (let (
    (startup (unwrap! (map-get? startup-profiles startup-id) ERR_NOT_FOUND))
    (mentor (unwrap! (map-get? mentor-profiles mentor-id) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get founder startup)) ERR_NOT_AUTHORIZED)
    (asserts! (is-mentor-available mentor-id) ERR_INVALID_INPUT)
    (asserts! (> (len goals) u0) ERR_INVALID_INPUT)
    
    ;; Check if mentorship relationship already exists
    (asserts! (is-none (map-get? mentorship-relationships { mentor-id: mentor-id, startup-id: startup-id }))
              ERR_ALREADY_EXISTS)
    
    (map-set mentorship-relationships
      { mentor-id: mentor-id, startup-id: startup-id }
      {
        start-date: block-height,
        planned-duration: u30, ;; 30 blocks default
        status: MENTORSHIP_REQUESTED,
        sessions-completed: u0,
        progress-rating: u0,
        mentor-feedback: "",
        startup-feedback: "",
        goals: goals,
        achievements: "",
        next-session-date: none
      }
    )
    
    (ok true)
  )
)

(define-public (accept-mentorship (startup-id uint) (mentor-id uint))
  (let (
    (relationship (unwrap! (map-get? mentorship-relationships { mentor-id: mentor-id, startup-id: startup-id })
                          ERR_NOT_FOUND))
    (mentor (unwrap! (map-get? mentor-profiles mentor-id) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get mentor mentor)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status relationship) MENTORSHIP_REQUESTED) ERR_INVALID_INPUT)
    
    (map-set mentorship-relationships
      { mentor-id: mentor-id, startup-id: startup-id }
      (merge relationship {
        status: MENTORSHIP_ACTIVE,
        next-session-date: (some (+ block-height u7)) ;; Schedule first session in 7 blocks
      })
    )
    
    ;; Update mentor's current mentees count
    (map-set mentor-profiles
      mentor-id
      (merge mentor {
        current-mentees: (+ (get current-mentees mentor) u1)
      })
    )
    
    (var-set active-mentorships (+ (var-get active-mentorships) u1))
    
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-startup-profile (startup-id uint))
  (map-get? startup-profiles startup-id)
)

(define-read-only (get-mentor-profile (mentor-id uint))
  (map-get? mentor-profiles mentor-id)
)

(define-read-only (get-evaluation-details (evaluation-id uint))
  (map-get? startup-evaluations evaluation-id)
)

(define-read-only (get-mentorship-status (mentor-id uint) (startup-id uint))
  (map-get? mentorship-relationships { mentor-id: mentor-id, startup-id: startup-id })
)

(define-read-only (get-platform-statistics)
  {
    total-startups: (var-get total-startups),
    total-mentors: (var-get total-mentors),
    active-mentorships: (var-get active-mentorships),
    success-rate: (if (> (var-get total-startups) u0)
                    (/ (* (var-get active-mentorships) u100) (var-get total-startups))
                    u0)
  }
)

(define-read-only (is-contract-owner (user principal))
  (is-eq user CONTRACT_OWNER)
)


;; title: startup-evaluation-and-mentorship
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

