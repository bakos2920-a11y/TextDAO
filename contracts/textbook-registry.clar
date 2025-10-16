;; TextDAO Textbook Registry Contract
;; Manages textbook creation, authorship, and contribution tracking

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u1001))
(define-constant ERR-TEXTBOOK-NOT-FOUND (err u1002))
(define-constant ERR-INVALID-PARAMETERS (err u1003))
(define-constant ERR-ALREADY-EXISTS (err u1004))
(define-constant ERR-INVALID-STATUS (err u1005))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u1006))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-TITLE-LENGTH u100)
(define-constant MAX-SUBJECT-LENGTH u50)
(define-constant MAX-DESCRIPTION-LENGTH u500)
(define-constant MAX-CONTRIBUTION-DESC-LENGTH u300)
(define-constant MIN-QUALITY-SCORE u1)
(define-constant MAX-QUALITY-SCORE u10)
(define-constant BASE-REWARD u50)

;; Data variables
(define-data-var next-textbook-id uint u1)
(define-data-var total-textbooks uint u0)
(define-data-var total-contributions uint u0)

;; Textbook status enum
(define-constant STATUS-DRAFT "draft")
(define-constant STATUS-PUBLISHED "published")
(define-constant STATUS-ARCHIVED "archived")
(define-constant STATUS-UNDER-REVIEW "under-review")

;; Contribution type enum
(define-constant CONTRIB-WRITING "writing")
(define-constant CONTRIB-EDITING "editing")
(define-constant CONTRIB-REVIEWING "reviewing")
(define-constant CONTRIB-ILLUSTRATION "illustration")

;; Data structures
(define-map textbooks
  { textbook-id: uint }
  {
    title: (string-ascii 100),
    subject: (string-ascii 50),
    description: (string-ascii 500),
    primary-author: principal,
    status: (string-ascii 20),
    quality-score: uint,
    creation-time: uint,
    last-updated: uint,
    total-contributors: uint,
    total-contributions: uint
  }
)

(define-map textbook-authors
  { textbook-id: uint, author: principal }
  {
    contribution-count: uint,
    total-reward-earned: uint,
    first-contribution: uint,
    last-contribution: uint,
    author-role: (string-ascii 20)
  }
)

(define-map author-stats
  { author: principal }
  {
    total-textbooks: uint,
    total-contributions: uint,
    total-rewards-earned: uint,
    reputation-score: uint,
    join-date: uint
  }
)

(define-map contributions
  { contribution-id: uint }
  {
    textbook-id: uint,
    author: principal,
    contribution-type: (string-ascii 20),
    description: (string-ascii 300),
    timestamp: uint,
    reward-amount: uint,
    verified: bool
  }
)

(define-map textbook-contributors
  { textbook-id: uint }
  { contributors: (list 50 principal) }
)

;; Private functions
(define-private (is-valid-status (status (string-ascii 20)))
  (or 
    (is-eq status STATUS-DRAFT)
    (is-eq status STATUS-PUBLISHED)
    (is-eq status STATUS-ARCHIVED)
    (is-eq status STATUS-UNDER-REVIEW)
  )
)

(define-private (is-valid-contribution-type (contrib-type (string-ascii 20)))
  (or 
    (is-eq contrib-type CONTRIB-WRITING)
    (is-eq contrib-type CONTRIB-EDITING)
    (is-eq contrib-type CONTRIB-REVIEWING)
    (is-eq contrib-type CONTRIB-ILLUSTRATION)
  )
)

(define-private (calculate-contribution-reward (contrib-type (string-ascii 20)))
  (if (is-eq contrib-type CONTRIB-WRITING)
    (+ BASE-REWARD u25) ;; 75 tokens for writing
    (if (is-eq contrib-type CONTRIB-EDITING)
      (+ BASE-REWARD u15) ;; 65 tokens for editing
      (if (is-eq contrib-type CONTRIB-REVIEWING)
        (+ BASE-REWARD u10) ;; 60 tokens for reviewing
        BASE-REWARD ;; 50 tokens for illustration
      )
    )
  )
)

(define-private (update-author-stats (author principal) (reward uint))
  (let (
    (current-stats (default-to 
      { total-textbooks: u0, total-contributions: u0, total-rewards-earned: u0, reputation-score: u1, join-date: stacks-block-height }
      (map-get? author-stats { author: author })
    ))
  )
    (map-set author-stats
      { author: author }
      {
        total-textbooks: (get total-textbooks current-stats),
        total-contributions: (+ (get total-contributions current-stats) u1),
        total-rewards-earned: (+ (get total-rewards-earned current-stats) reward),
        reputation-score: (get reputation-score current-stats),
        join-date: (get join-date current-stats)
      }
    )
  )
)

;; Public functions

;; Create a new textbook
(define-public (create-textbook 
    (title (string-ascii 100)) 
    (subject (string-ascii 50)) 
    (description (string-ascii 500))
  )
  (let (
    (textbook-id (var-get next-textbook-id))
    (current-time stacks-block-height)
  )
    ;; Validate inputs
    (asserts! (> (len title) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len subject) u0) ERR-INVALID-PARAMETERS)
    (asserts! (<= (len title) MAX-TITLE-LENGTH) ERR-INVALID-PARAMETERS)
    (asserts! (<= (len subject) MAX-SUBJECT-LENGTH) ERR-INVALID-PARAMETERS)
    (asserts! (<= (len description) MAX-DESCRIPTION-LENGTH) ERR-INVALID-PARAMETERS)
    
    ;; Create textbook record
    (map-set textbooks
      { textbook-id: textbook-id }
      {
        title: title,
        subject: subject,
        description: description,
        primary-author: tx-sender,
        status: STATUS-DRAFT,
        quality-score: u5,
        creation-time: current-time,
        last-updated: current-time,
        total-contributors: u1,
        total-contributions: u1
      }
    )
    
    ;; Add creator as primary author
    (map-set textbook-authors
      { textbook-id: textbook-id, author: tx-sender }
      {
        contribution-count: u1,
        total-reward-earned: u0,
        first-contribution: current-time,
        last-contribution: current-time,
        author-role: "primary-author"
      }
    )
    
    ;; Initialize contributors list
    (map-set textbook-contributors
      { textbook-id: textbook-id }
      { contributors: (list tx-sender) }
    )
    
    ;; Update author stats
    (let (
      (current-stats (default-to 
        { total-textbooks: u0, total-contributions: u0, total-rewards-earned: u0, reputation-score: u1, join-date: current-time }
        (map-get? author-stats { author: tx-sender })
      ))
    )
      (map-set author-stats
        { author: tx-sender }
        {
          total-textbooks: (+ (get total-textbooks current-stats) u1),
          total-contributions: (+ (get total-contributions current-stats) u1),
          total-rewards-earned: (get total-rewards-earned current-stats),
          reputation-score: (get reputation-score current-stats),
          join-date: (get join-date current-stats)
        }
      )
    )
    
    ;; Update global counters
    (var-set next-textbook-id (+ textbook-id u1))
    (var-set total-textbooks (+ (var-get total-textbooks) u1))
    (var-set total-contributions (+ (var-get total-contributions) u1))
    
    (ok textbook-id)
  )
)

;; Add a contribution to an existing textbook
(define-public (add-contribution 
    (textbook-id uint) 
    (contribution-type (string-ascii 20)) 
    (description (string-ascii 300))
  )
  (let (
    (textbook (unwrap! (map-get? textbooks { textbook-id: textbook-id }) ERR-TEXTBOOK-NOT-FOUND))
    (contribution-id (var-get total-contributions))
    (current-time stacks-block-height)
    (reward (calculate-contribution-reward contribution-type))
  )
    ;; Validate inputs
    (asserts! (is-valid-contribution-type contribution-type) ERR-INVALID-PARAMETERS)
    (asserts! (> (len description) u0) ERR-INVALID-PARAMETERS)
    (asserts! (<= (len description) MAX-CONTRIBUTION-DESC-LENGTH) ERR-INVALID-PARAMETERS)
    (asserts! (not (is-eq (get status textbook) STATUS-ARCHIVED)) ERR-INVALID-STATUS)
    
    ;; Record contribution
    (map-set contributions
      { contribution-id: contribution-id }
      {
        textbook-id: textbook-id,
        author: tx-sender,
        contribution-type: contribution-type,
        description: description,
        timestamp: current-time,
        reward-amount: reward,
        verified: false
      }
    )
    
    ;; Update or create textbook-author record
    (let (
      (author-record (default-to
        { contribution-count: u0, total-reward-earned: u0, first-contribution: current-time, last-contribution: current-time, author-role: "contributor" }
        (map-get? textbook-authors { textbook-id: textbook-id, author: tx-sender })
      ))
    )
      (map-set textbook-authors
        { textbook-id: textbook-id, author: tx-sender }
        {
          contribution-count: (+ (get contribution-count author-record) u1),
          total-reward-earned: (+ (get total-reward-earned author-record) reward),
          first-contribution: (get first-contribution author-record),
          last-contribution: current-time,
          author-role: (get author-role author-record)
        }
      )
    )
    
    ;; Update textbook stats
    (map-set textbooks
      { textbook-id: textbook-id }
      (merge textbook {
        last-updated: current-time,
        total-contributions: (+ (get total-contributions textbook) u1)
      })
    )
    
    ;; Update author global stats
    (update-author-stats tx-sender reward)
    
    ;; Update global contribution counter
    (var-set total-contributions (+ (var-get total-contributions) u1))
    
    (ok contribution-id)
  )
)

;; Update textbook status (only primary author or contract owner)
(define-public (update-textbook-status (textbook-id uint) (new-status (string-ascii 20)))
  (let (
    (textbook (unwrap! (map-get? textbooks { textbook-id: textbook-id }) ERR-TEXTBOOK-NOT-FOUND))
  )
    ;; Validate status
    (asserts! (is-valid-status new-status) ERR-INVALID-PARAMETERS)
    
    ;; Check permissions
    (asserts! (or 
      (is-eq tx-sender (get primary-author textbook))
      (is-eq tx-sender CONTRACT-OWNER)
    ) ERR-NOT-AUTHORIZED)
    
    ;; Update status
    (map-set textbooks
      { textbook-id: textbook-id }
      (merge textbook {
        status: new-status,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Update quality score (only for published textbooks)
(define-public (update-quality-score (textbook-id uint) (new-score uint))
  (let (
    (textbook (unwrap! (map-get? textbooks { textbook-id: textbook-id }) ERR-TEXTBOOK-NOT-FOUND))
  )
    ;; Validate score range
    (asserts! (and (>= new-score MIN-QUALITY-SCORE) (<= new-score MAX-QUALITY-SCORE)) ERR-INVALID-PARAMETERS)
    
    ;; Only update published textbooks
    (asserts! (is-eq (get status textbook) STATUS-PUBLISHED) ERR-INVALID-STATUS)
    
    ;; Update quality score
    (map-set textbooks
      { textbook-id: textbook-id }
      (merge textbook {
        quality-score: new-score,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get textbook information
(define-read-only (get-textbook-info (textbook-id uint))
  (map-get? textbooks { textbook-id: textbook-id })
)

;; Get author statistics for a textbook
(define-read-only (get-textbook-author-stats (textbook-id uint) (author principal))
  (map-get? textbook-authors { textbook-id: textbook-id, author: author })
)

;; Get global author statistics
(define-read-only (get-author-stats (author principal))
  (map-get? author-stats { author: author })
)

;; Get contribution details
(define-read-only (get-contribution-info (contribution-id uint))
  (map-get? contributions { contribution-id: contribution-id })
)

;; Get textbook contributors list
(define-read-only (get-textbook-contributors (textbook-id uint))
  (map-get? textbook-contributors { textbook-id: textbook-id })
)

;; Get global statistics
(define-read-only (get-global-stats)
  {
    total-textbooks: (var-get total-textbooks),
    total-contributions: (var-get total-contributions),
    next-textbook-id: (var-get next-textbook-id)
  }
)

;; Get textbooks by status
(define-read-only (get-textbook-by-status-count (status (string-ascii 20)))
  ;; This would require iteration in a full implementation
  ;; For now, return a placeholder
  u0
)

;; Check if user is author of textbook
(define-read-only (is-textbook-author (textbook-id uint) (author principal))
  (is-some (map-get? textbook-authors { textbook-id: textbook-id, author: author }))
)

;; title: textbook-registry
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

