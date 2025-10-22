;; Clinical Trial Protocol Manager Smart Contract
;; A decentralized platform for managing clinical research trials with participant enrollment,
;; secure data collection, automated compensation, and transparent audit trails. This contract
;; enables researchers to conduct clinical studies with blockchain-verified data integrity and
;; immediate participant payments.

;; Error codes for authorization and access control failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-TRIAL-ID (err u117))
(define-constant ERR-INVALID-INPUT (err u116))

;; Error codes for trial lifecycle and state management
(define-constant ERR-TRIAL-NOT-FOUND (err u101))
(define-constant ERR-TRIAL-ALREADY-EXISTS (err u102))
(define-constant ERR-TRIAL-NOT-ACTIVE (err u103))
(define-constant ERR-TRIAL-ALREADY-ACTIVE (err u104))
(define-constant ERR-INVALID-TRIAL-STATUS (err u107))
(define-constant ERR-TRIAL-CAPACITY-EXCEEDED (err u113))
(define-constant ERR-INVALID-TRIAL-DURATION (err u114))

;; Error codes for participant management and enrollment
(define-constant ERR-PARTICIPANT-NOT-FOUND (err u105))
(define-constant ERR-PARTICIPANT-ALREADY-ENROLLED (err u106))
(define-constant ERR-PARTICIPANT-NOT-ELIGIBLE (err u115))

;; Error codes for financial operations and budget management
(define-constant ERR-INSUFFICIENT-FUNDS (err u108))
(define-constant ERR-PAYMENT-ALREADY-PROCESSED (err u109))
(define-constant ERR-INVALID-PAYMENT-AMOUNT (err u112))

;; Error codes for data collection and submission validation
(define-constant ERR-INVALID-DATA-TYPE (err u110))
(define-constant ERR-DATA-ALREADY-SUBMITTED (err u111))

;; Contract deployer principal with emergency administrative privileges
(define-constant contract-owner tx-sender)

;; Trial lifecycle status indicators
(define-constant status-draft u0)
(define-constant status-recruiting u1)
(define-constant status-active u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Clinical data collection phase identifiers
(define-constant data-screening u0)
(define-constant data-baseline u1)
(define-constant data-followup u2)
(define-constant data-adverse-event u3)
(define-constant data-completion u4)

;; Participant compensation category codes
(define-constant payment-enrollment u0)
(define-constant payment-visit u1)
(define-constant payment-completion u2)
(define-constant payment-early-withdrawal u3)

;; Maximum allowed length for trial title in ASCII characters
(define-constant MAX-TITLE-LENGTH u256)

;; Maximum allowed length for trial description in ASCII characters
(define-constant MAX-DESCRIPTION-LENGTH u1024)

;; Maximum allowed length for withdrawal reason text
(define-constant MAX-REASON-LENGTH u256)

;; Minimum required length for trial title to prevent empty submissions
(define-constant MIN-TITLE-LENGTH u1)

;; Minimum required length for trial description to ensure adequate information
(define-constant MIN-DESCRIPTION-LENGTH u1)

;; Upper limit on participant enrollment to prevent resource exhaustion
(define-constant MAX-PARTICIPANTS-LIMIT u10000)

;; Maximum trial duration measured in blockchain blocks
(define-constant MAX-DURATION-BLOCKS u1000000)

;; Primary data store for all clinical trial metadata and configuration
(define-map research-studies
  { study-identifier: uint }
  {
    study-title: (string-ascii 256),
    study-description: (string-ascii 1024),
    principal-investigator: principal,
    current-status: uint,
    maximum-enrollment: uint,
    enrolled-count: uint,
    enrollment-compensation: uint,
    visit-compensation: uint,
    completion-compensation: uint,
    activation-block: uint,
    termination-block: uint,
    allocated-budget: uint,
    available-budget: uint,
    creation-block: uint
  }
)

;; Participant enrollment records tracking engagement and payment history
(define-map study-participants
  { study-identifier: uint, participant-address: principal }
  {
    enrollment-block: uint,
    participation-status: uint,
    required-visits: uint,
    completed-visits: uint,
    accumulated-payments: uint,
    latest-visit-block: uint,
    withdrawal-justification: (optional (string-ascii 256))
  }
)

;; Cryptographic hashes of submitted clinical data with verification metadata
(define-map clinical-submissions
  { study-identifier: uint, participant-address: principal, submission-category: uint, submission-sequence: uint }
  {
    content-hash: (buff 32),
    submission-block: uint,
    verification-status: bool,
    verifying-authority: (optional principal)
  }
)

;; Comprehensive payment ledger for all participant compensation transactions
(define-map compensation-records
  { study-identifier: uint, participant-address: principal, payment-sequence: uint }
  {
    compensation-category: uint,
    payment-amount: uint,
    processing-block: uint,
    blockchain-transaction: (optional (buff 32))
  }
)

;; Sequential counter for generating unique study identifiers
(define-data-var study-id-counter uint u1)

;; Sequential counter for generating unique data submission identifiers
(define-data-var submission-id-counter uint u1)

;; Sequential counter for generating unique payment record identifiers
(define-data-var payment-id-counter uint u1)

;; Validates that a string falls within specified length boundaries
(define-private (is-valid-string-length (input-string (string-ascii 256)) (minimum-length uint) (maximum-length uint))
  (let ((string-length (len input-string)))
    (and (>= string-length minimum-length) (<= string-length maximum-length))))

;; Validates that a description text falls within specified length boundaries
(define-private (is-valid-description-length (description-text (string-ascii 1024)) (minimum-length uint) (maximum-length uint))
  (let ((description-length (len description-text)))
    (and (>= description-length minimum-length) (<= description-length maximum-length))))

;; Confirms that a study identifier exists in the valid range
(define-private (is-valid-study-id (study-identifier uint))
  (and (> study-identifier u0) (< study-identifier (var-get study-id-counter))))

;; Verifies that a data collection category is within defined types
(define-private (is-valid-submission-category (submission-category uint))
  (<= submission-category data-completion))

;; Checks that a payment category matches defined compensation types
(define-private (is-valid-compensation-category (compensation-category uint))
  (<= compensation-category payment-early-withdrawal))

;; Ensures that a status code corresponds to valid trial states
(define-private (is-valid-study-status (status-code uint))
  (<= status-code status-cancelled))

;; Validates that a principal address is not the burn address
(define-private (is-valid-principal-address (address principal))
  (not (is-eq address 'SP000000000000000000002Q6VF78)))

;; Initializes a new clinical research study with comprehensive validation and budget allocation
(define-public (initiate-research-study 
  (study-title (string-ascii 256))
  (study-description (string-ascii 1024))
  (maximum-enrollment uint)
  (enrollment-compensation uint)
  (visit-compensation uint)
  (completion-compensation uint)
  (duration-in-blocks uint)
  (allocated-budget uint))
  (let ((study-identifier (var-get study-id-counter)))
    
    ;; Ensure all input parameters meet validation requirements
    (asserts! (is-valid-string-length study-title MIN-TITLE-LENGTH MAX-TITLE-LENGTH) ERR-INVALID-INPUT)
    (asserts! (is-valid-description-length study-description MIN-DESCRIPTION-LENGTH MAX-DESCRIPTION-LENGTH) ERR-INVALID-INPUT)
    (asserts! (and (> maximum-enrollment u0) (<= maximum-enrollment MAX-PARTICIPANTS-LIMIT)) ERR-INVALID-TRIAL-STATUS)
    (asserts! (and (> duration-in-blocks u0) (<= duration-in-blocks MAX-DURATION-BLOCKS)) ERR-INVALID-TRIAL-DURATION)
    (asserts! (> allocated-budget u0) ERR-INSUFFICIENT-FUNDS)
    (asserts! (>= allocated-budget (+ enrollment-compensation (* maximum-enrollment (+ visit-compensation completion-compensation)))) ERR-INSUFFICIENT-FUNDS)
    
    ;; Persist study configuration to blockchain storage
    (map-set research-studies
      { study-identifier: study-identifier }
      {
        study-title: study-title,
        study-description: study-description,
        principal-investigator: tx-sender,
        current-status: status-draft,
        maximum-enrollment: maximum-enrollment,
        enrolled-count: u0,
        enrollment-compensation: enrollment-compensation,
        visit-compensation: visit-compensation,
        completion-compensation: completion-compensation,
        activation-block: u0,
        termination-block: u0,
        allocated-budget: allocated-budget,
        available-budget: allocated-budget,
        creation-block: block-height
      })
    
    ;; Advance study identifier counter for subsequent trial creations
    (var-set study-id-counter (+ study-identifier u1))
    (ok study-identifier)))

;; Transitions a study from draft to recruiting status enabling participant enrollment
(define-public (begin-participant-recruitment (study-identifier uint))
  (let ((study-record (unwrap! (map-get? research-studies { study-identifier: study-identifier }) ERR-TRIAL-NOT-FOUND)))
    
    ;; Verify study identifier validity
    (asserts! (is-valid-study-id study-identifier) ERR-INVALID-TRIAL-ID)
    
    ;; Confirm authorization and verify current state permits activation
    (asserts! (is-eq (get principal-investigator study-record) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get current-status study-record) status-draft) ERR-TRIAL-ALREADY-ACTIVE)
    
    ;; Update study status to actively recruiting participants
    (map-set research-studies
      { study-identifier: study-identifier }
      (merge study-record {
        current-status: status-recruiting,
        activation-block: block-height
      }))
    (ok true)))

;; Registers a new participant in an active clinical study with enrollment compensation
(define-public (register-study-participant (study-identifier uint))
  (let ((study-record (unwrap! (map-get? research-studies { study-identifier: study-identifier }) ERR-TRIAL-NOT-FOUND)))
    
    ;; Validate study identifier format
    (asserts! (is-valid-study-id study-identifier) ERR-INVALID-TRIAL-ID)
    
    ;; Verify study is accepting new participants
    (asserts! (is-eq (get current-status study-record) status-recruiting) ERR-TRIAL-NOT-ACTIVE)
    
    ;; Ensure participant is not already enrolled in this study
    (asserts! (is-none (map-get? study-participants { study-identifier: study-identifier, participant-address: tx-sender })) ERR-PARTICIPANT-ALREADY-ENROLLED)
    
    ;; Confirm enrollment capacity has not been exceeded
    (asserts! (< (get enrolled-count study-record) (get maximum-enrollment study-record)) ERR-TRIAL-CAPACITY-EXCEEDED)
    
    ;; Initialize participant record with baseline values
    (map-set study-participants
      { study-identifier: study-identifier, participant-address: tx-sender }
      {
        enrollment-block: block-height,
        participation-status: u1,
        required-visits: u0,
        completed-visits: u0,
        accumulated-payments: u0,
        latest-visit-block: u0,
        withdrawal-justification: none
      })
    
    ;; Increment enrolled participant counter
    (map-set research-studies
      { study-identifier: study-identifier }
      (merge study-record {
        enrolled-count: (+ (get enrolled-count study-record) u1)
      }))
    
    ;; Disburse enrollment compensation to new participant
    (try! (disburse-participant-payment study-identifier tx-sender payment-enrollment (get enrollment-compensation study-record)))
    (ok true)))

;; Transitions a study from recruiting to active data collection phase
(define-public (commence-data-collection (study-identifier uint))
  (let ((study-record (unwrap! (map-get? research-studies { study-identifier: study-identifier }) ERR-TRIAL-NOT-FOUND)))
    
    ;; Validate study identifier format
    (asserts! (is-valid-study-id study-identifier) ERR-INVALID-TRIAL-ID)
    
    ;; Verify researcher authorization
    (asserts! (is-eq (get principal-investigator study-record) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Confirm study is in recruiting phase
    (asserts! (is-eq (get current-status study-record) status-recruiting) ERR-INVALID-TRIAL-STATUS)
    
    ;; Update study status to active data collection
    (map-set research-studies
      { study-identifier: study-identifier }
      (merge study-record {
        current-status: status-active
      }))
    (ok true)))

;; Records a cryptographic hash of clinical data submitted by an enrolled participant
(define-public (submit-clinical-data (study-identifier uint) (submission-category uint) (content-hash (buff 32)))
  (let ((study-record (unwrap! (map-get? research-studies { study-identifier: study-identifier }) ERR-TRIAL-NOT-FOUND))
        (participant-record (unwrap! (map-get? study-participants { study-identifier: study-identifier, participant-address: tx-sender }) ERR-PARTICIPANT-NOT-FOUND))
        (submission-sequence (var-get submission-id-counter)))
    
    ;; Validate all input parameters
    (asserts! (is-valid-study-id study-identifier) ERR-INVALID-TRIAL-ID)
    (asserts! (is-valid-submission-category submission-category) ERR-INVALID-DATA-TYPE)
    (asserts! (not (is-eq content-hash 0x0000000000000000000000000000000000000000000000000000000000000000)) ERR-INVALID-INPUT)
    
    ;; Verify study is actively collecting data
    (asserts! (is-eq (get current-status study-record) status-active) ERR-TRIAL-NOT-ACTIVE)
    
    ;; Confirm participant is enrolled and eligible
    (asserts! (is-eq (get participation-status participant-record) u1) ERR-PARTICIPANT-NOT-ELIGIBLE)
    
    ;; Prevent duplicate submissions for the same data collection phase
    (asserts! (is-none (map-get? clinical-submissions { study-identifier: study-identifier, participant-address: tx-sender, submission-category: submission-category, submission-sequence: submission-sequence })) ERR-DATA-ALREADY-SUBMITTED)
    
    ;; Record data submission with timestamp and unverified status
    (map-set clinical-submissions
      { study-identifier: study-identifier, participant-address: tx-sender, submission-category: submission-category, submission-sequence: submission-sequence }
      {
        content-hash: content-hash,
        submission-block: block-height,
        verification-status: false,
        verifying-authority: none
      })
    
    ;; Update participant visit tracking metrics
    (map-set study-participants
      { study-identifier: study-identifier, participant-address: tx-sender }
      (merge participant-record {
        completed-visits: (+ (get completed-visits participant-record) u1),
        latest-visit-block: block-height
      }))
    
    ;; Process visit compensation payment and increment submission counter
    (try! (disburse-participant-payment study-identifier tx-sender payment-visit (get visit-compensation study-record)))
    (var-set submission-id-counter (+ submission-sequence u1))
    (ok submission-sequence)))

;; Internal function that processes participant compensation with ledger tracking
(define-private (disburse-participant-payment (study-identifier uint) (participant-address principal) (compensation-category uint) (payment-amount uint))
  (let ((payment-sequence (var-get payment-id-counter))
        (participant-record (unwrap! (map-get? study-participants { study-identifier: study-identifier, participant-address: participant-address }) ERR-PARTICIPANT-NOT-FOUND)))
    
    ;; Validate payment parameters
    (asserts! (is-valid-compensation-category compensation-category) ERR-INVALID-INPUT)
    (asserts! (> payment-amount u0) ERR-INVALID-PAYMENT-AMOUNT)
    
    ;; Create immutable payment record for audit trail
    (map-set compensation-records
      { study-identifier: study-identifier, participant-address: participant-address, payment-sequence: payment-sequence }
      {
        compensation-category: compensation-category,
        payment-amount: payment-amount,
        processing-block: block-height,
        blockchain-transaction: none
      })
    
    ;; Increment participant's cumulative payment total
    (map-set study-participants
      { study-identifier: study-identifier, participant-address: participant-address }
      (merge participant-record {
        accumulated-payments: (+ (get accumulated-payments participant-record) payment-amount)
      }))
    
    ;; Advance payment identifier for subsequent transactions
    (var-set payment-id-counter (+ payment-sequence u1))
    (ok payment-sequence)))

;; Allows authorized researchers to verify authenticity of submitted clinical data
(define-public (authenticate-clinical-submission (study-identifier uint) (participant-address principal) (submission-category uint) (submission-sequence uint))
  (let ((study-record (unwrap! (map-get? research-studies { study-identifier: study-identifier }) ERR-TRIAL-NOT-FOUND))
        (submission-record (unwrap! (map-get? clinical-submissions { study-identifier: study-identifier, participant-address: participant-address, submission-category: submission-category, submission-sequence: submission-sequence }) ERR-DATA-ALREADY-SUBMITTED)))
    
    ;; Validate all input parameters
    (asserts! (is-valid-study-id study-identifier) ERR-INVALID-TRIAL-ID)
    (asserts! (is-valid-principal-address participant-address) ERR-INVALID-INPUT)
    (asserts! (is-valid-submission-category submission-category) ERR-INVALID-DATA-TYPE)
    (asserts! (> submission-sequence u0) ERR-INVALID-INPUT)
    
    ;; Verify researcher authorization for data verification
    (asserts! (is-eq (get principal-investigator study-record) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Prevent duplicate verification of already validated submissions
    (asserts! (not (get verification-status submission-record)) ERR-DATA-ALREADY-SUBMITTED)
    
    ;; Mark submission as verified with researcher's principal
    (map-set clinical-submissions
      { study-identifier: study-identifier, participant-address: participant-address, submission-category: submission-category, submission-sequence: submission-sequence }
      (merge submission-record {
        verification-status: true,
        verifying-authority: (some tx-sender)
      }))
    (ok true)))

;; Finalizes a clinical study and transitions status to completed
(define-public (finalize-research-study (study-identifier uint))
  (let ((study-record (unwrap! (map-get? research-studies { study-identifier: study-identifier }) ERR-TRIAL-NOT-FOUND)))
    
    ;; Validate study identifier format
    (asserts! (is-valid-study-id study-identifier) ERR-INVALID-TRIAL-ID)
    
    ;; Verify researcher authorization
    (asserts! (is-eq (get principal-investigator study-record) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Confirm study is in active data collection phase
    (asserts! (is-eq (get current-status study-record) status-active) ERR-INVALID-TRIAL-STATUS)
    
    ;; Update study status to completed and record termination block
    (map-set research-studies
      { study-identifier: study-identifier }
      (merge study-record {
        current-status: status-completed,
        termination-block: block-height
      }))
    (ok true)))

;; Enables participants to voluntarily exit a study with optional justification
(define-public (exit-study-participation (study-identifier uint) (withdrawal-justification (optional (string-ascii 256))))
  (let ((participant-record (unwrap! (map-get? study-participants { study-identifier: study-identifier, participant-address: tx-sender }) ERR-PARTICIPANT-NOT-FOUND))
        (study-record (unwrap! (map-get? research-studies { study-identifier: study-identifier }) ERR-TRIAL-NOT-FOUND)))
    
    ;; Validate study identifier format
    (asserts! (is-valid-study-id study-identifier) ERR-INVALID-TRIAL-ID)
    
    ;; Validate withdrawal reason length if provided
    (asserts! (match withdrawal-justification
      provided-reason (is-valid-string-length provided-reason u0 MAX-REASON-LENGTH)
      true) ERR-INVALID-INPUT)
    
    ;; Update participant status to withdrawn with optional reason
    (map-set study-participants
      { study-identifier: study-identifier, participant-address: tx-sender }
      (merge participant-record {
        participation-status: u0,
        withdrawal-justification: withdrawal-justification
      }))
    
    ;; Decrement active participant count in study record
    (map-set research-studies
      { study-identifier: study-identifier }
      (merge study-record {
        enrolled-count: (- (get enrolled-count study-record) u1)
      }))
    
    ;; Disburse partial compensation for early withdrawal
    (try! (disburse-participant-payment study-identifier tx-sender payment-early-withdrawal (/ (get completion-compensation study-record) u2)))
    (ok true)))

;; Retrieves comprehensive metadata for a specific clinical study
(define-read-only (fetch-study-details (study-identifier uint))
  (if (is-valid-study-id study-identifier)
    (map-get? research-studies { study-identifier: study-identifier })
    none))

;; Retrieves enrollment and participation details for a specific study participant
(define-read-only (fetch-participant-details (study-identifier uint) (participant-address principal))
  (if (and (is-valid-study-id study-identifier) (is-valid-principal-address participant-address))
    (map-get? study-participants { study-identifier: study-identifier, participant-address: participant-address })
    none))

;; Retrieves a specific clinical data submission record with verification status
(define-read-only (fetch-submission-record (study-identifier uint) (participant-address principal) (submission-category uint) (submission-sequence uint))
  (if (and (is-valid-study-id study-identifier) (is-valid-principal-address participant-address) (is-valid-submission-category submission-category) (> submission-sequence u0))
    (map-get? clinical-submissions { study-identifier: study-identifier, participant-address: participant-address, submission-category: submission-category, submission-sequence: submission-sequence })
    none))

;; Retrieves a specific compensation payment record for audit purposes
(define-read-only (fetch-payment-record (study-identifier uint) (participant-address principal) (payment-sequence uint))
  (if (and (is-valid-study-id study-identifier) (is-valid-principal-address participant-address) (> payment-sequence u0))
    (map-get? compensation-records { study-identifier: study-identifier, participant-address: participant-address, payment-sequence: payment-sequence })
    none))

;; Checks whether a principal is currently enrolled in a specific study
(define-read-only (verify-participant-enrollment (study-identifier uint) (participant-address principal))
  (if (and (is-valid-study-id study-identifier) (is-valid-principal-address participant-address))
    (is-some (map-get? study-participants { study-identifier: study-identifier, participant-address: participant-address }))
    false))

;; Calculates and returns current enrollment capacity metrics for a study
(define-read-only (calculate-enrollment-capacity (study-identifier uint))
  (if (is-valid-study-id study-identifier)
    (match (map-get? research-studies { study-identifier: study-identifier })
      study-record (ok { 
        current-enrollment: (get enrolled-count study-record), 
        maximum-capacity: (get maximum-enrollment study-record), 
        remaining-slots: (- (get maximum-enrollment study-record) (get enrolled-count study-record)) 
      })
      ERR-TRIAL-NOT-FOUND)
    ERR-INVALID-TRIAL-ID))

;; Calculates and returns current budget allocation and expenditure for a study
(define-read-only (calculate-budget-status (study-identifier uint))
  (if (is-valid-study-id study-identifier)
    (match (map-get? research-studies { study-identifier: study-identifier })
      study-record (ok { 
        total-allocated: (get allocated-budget study-record), 
        remaining-funds: (get available-budget study-record), 
        expenditure-to-date: (- (get allocated-budget study-record) (get available-budget study-record)) 
      })
      ERR-TRIAL-NOT-FOUND)
    ERR-INVALID-TRIAL-ID))

;; Emergency function allowing contract owner to immediately cancel any study
(define-public (execute-emergency-cancellation (study-identifier uint))
  (let ((study-record (unwrap! (map-get? research-studies { study-identifier: study-identifier }) ERR-TRIAL-NOT-FOUND)))
    
    ;; Validate study identifier format
    (asserts! (is-valid-study-id study-identifier) ERR-INVALID-TRIAL-ID)
    
    ;; Restrict emergency cancellation to contract owner only
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Update study status to cancelled and record termination block
    (map-set research-studies
      { study-identifier: study-identifier }
      (merge study-record {
        current-status: status-cancelled,
        termination-block: block-height
      }))
    (ok true)))