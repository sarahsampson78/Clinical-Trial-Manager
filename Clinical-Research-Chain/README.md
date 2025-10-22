# Clinical Trial Protocol Manager Smart Contract

A decentralized platform for managing clinical research trials with participant enrollment, secure data collection, automated compensation, and transparent audit trails. This smart contract enables researchers to conduct clinical studies with blockchain-verified data integrity and immediate participant payments.

## Overview

The Clinical Trial Protocol Manager is a Clarity smart contract deployed on the Stacks blockchain that provides a transparent, tamper-proof infrastructure for managing clinical research trials. It addresses key challenges in clinical research including data integrity, participant compensation, enrollment management, and regulatory compliance through blockchain technology.

## Key Features

### Trial Management
- Create and configure clinical research studies with customizable parameters
- Manage trial lifecycle through defined status states (Draft, Recruiting, Active, Completed, Cancelled)
- Set participant enrollment limits and duration constraints
- Track trial budgets and financial allocations

### Participant Enrollment
- Streamlined participant enrollment process with capacity management
- Track participant status throughout study lifecycle
- Support for voluntary withdrawal with optional justification
- Automatic enrollment validation and eligibility checks

### Data Collection
- Secure submission of clinical data with cryptographic hash verification
- Support for multiple data collection phases (Screening, Baseline, Follow-up, Adverse Events, Completion)
- Principal investigator verification of submitted data
- Immutable audit trail for all data submissions

### Automated Compensation
- Immediate participant payments upon milestone completion
- Multiple compensation categories (Enrollment, Visit, Completion, Early Withdrawal)
- Budget tracking and validation for all payments
- Transparent payment history accessible to all parties

### Audit and Compliance
- Complete transaction history stored on-chain
- Read-only functions for data verification and reporting
- Emergency cancellation capabilities for contract owner
- Comprehensive error handling and validation

## Contract Architecture

### Data Structures

#### Research Studies Map
Stores all clinical trial metadata and configuration:
- Study identifier (unique ID)
- Title and description
- Principal investigator
- Current status
- Enrollment limits and counts
- Compensation rates
- Budget allocation
- Timeline information

#### Study Participants Map
Tracks participant enrollment and engagement:
- Enrollment timestamp
- Participation status
- Visit requirements and completion
- Payment history
- Withdrawal information

#### Clinical Submissions Map
Records all data submissions with verification:
- Content hash (cryptographic verification)
- Submission timestamp
- Verification status
- Verifying authority

#### Compensation Records Map
Maintains payment ledger:
- Payment category
- Amount
- Processing timestamp
- Transaction reference

### Status Codes

#### Trial Status
- 0: Draft (Initial state)
- 1: Recruiting (Accepting participants)
- 2: Active (Data collection in progress)
- 3: Completed (Study finished)
- 4: Cancelled (Study terminated)

#### Data Collection Phases
- 0: Screening
- 1: Baseline
- 2: Follow-up
- 3: Adverse Event
- 4: Completion

#### Payment Categories
- 0: Enrollment compensation
- 1: Visit compensation
- 2: Completion compensation
- 3: Early withdrawal compensation

## Public Functions

### Trial Management

#### create-research-study
```clarity
(create-research-study (study-title (string-ascii 256)) 
                       (study-description (string-ascii 1024)) 
                       (maximum-enrollment uint) 
                       (enrollment-compensation uint) 
                       (visit-compensation uint) 
                       (completion-compensation uint) 
                       (required-visits uint) 
                       (allocated-budget uint) 
                       (trial-duration uint))
```
Creates a new clinical trial with specified parameters. Returns the unique study identifier.

**Parameters:**
- study-title: Trial name (1-256 characters)
- study-description: Detailed trial description (1-1024 characters)
- maximum-enrollment: Maximum number of participants
- enrollment-compensation: Payment amount for enrollment
- visit-compensation: Payment amount per visit
- completion-compensation: Payment amount for study completion
- required-visits: Number of visits required per participant
- allocated-budget: Total budget allocated for the trial
- trial-duration: Duration in blocks

**Returns:** (response uint uint) - Study identifier on success

#### initiate-participant-recruitment
```clarity
(initiate-participant-recruitment (study-identifier uint))
```
Transitions a trial from Draft to Recruiting status, enabling participant enrollment.

**Parameters:**
- study-identifier: Unique trial ID

**Returns:** (response bool uint) - True on success

#### commence-trial-activities
```clarity
(commence-trial-activities (study-identifier uint))
```
Transitions a trial from Recruiting to Active status, beginning data collection.

**Parameters:**
- study-identifier: Unique trial ID

**Returns:** (response bool uint) - True on success

#### finalize-research-study
```clarity
(finalize-research-study (study-identifier uint))
```
Completes an active trial, transitioning to Completed status.

**Parameters:**
- study-identifier: Unique trial ID

**Returns:** (response bool uint) - True on success

### Participant Functions

#### register-study-participant
```clarity
(register-study-participant (study-identifier uint))
```
Enrolls the transaction sender as a participant in the specified trial.

**Parameters:**
- study-identifier: Unique trial ID

**Returns:** (response bool uint) - True on success

#### exit-study-participation
```clarity
(exit-study-participation (study-identifier uint) 
                          (withdrawal-justification (optional (string-ascii 256))))
```
Allows participants to voluntarily withdraw from a study with partial compensation.

**Parameters:**
- study-identifier: Unique trial ID
- withdrawal-justification: Optional reason for withdrawal

**Returns:** (response bool uint) - True on success

### Data Collection

#### submit-clinical-data
```clarity
(submit-clinical-data (study-identifier uint) 
                      (submission-category uint) 
                      (content-hash (buff 32)))
```
Submits clinical data as a cryptographic hash for verification.

**Parameters:**
- study-identifier: Unique trial ID
- submission-category: Data collection phase (0-4)
- content-hash: SHA-256 hash of the submitted data

**Returns:** (response uint uint) - Submission ID on success

#### authenticate-clinical-submission
```clarity
(authenticate-clinical-submission (study-identifier uint) 
                                  (participant-address principal) 
                                  (submission-category uint) 
                                  (submission-sequence uint))
```
Allows principal investigators to verify submitted clinical data.

**Parameters:**
- study-identifier: Unique trial ID
- participant-address: Participant's principal address
- submission-category: Data collection phase
- submission-sequence: Submission ID to verify

**Returns:** (response bool uint) - True on success

### Payment Functions

#### record-visit-completion
```clarity
(record-visit-completion (study-identifier uint) (participant-address principal))
```
Records a completed study visit and processes payment to participant.

**Parameters:**
- study-identifier: Unique trial ID
- participant-address: Participant's principal address

**Returns:** (response uint uint) - Payment sequence number on success

## Read-Only Functions

### fetch-study-details
```clarity
(fetch-study-details (study-identifier uint))
```
Retrieves complete metadata for a specific clinical trial.

**Returns:** (optional trial-record) - Trial details or none

### fetch-participant-details
```clarity
(fetch-participant-details (study-identifier uint) (participant-address principal))
```
Retrieves enrollment and participation information for a specific participant.

**Returns:** (optional participant-record) - Participant details or none

### fetch-submission-record
```clarity
(fetch-submission-record (study-identifier uint) 
                         (participant-address principal) 
                         (submission-category uint) 
                         (submission-sequence uint))
```
Retrieves a specific data submission with verification status.

**Returns:** (optional submission-record) - Submission details or none

### fetch-payment-record
```clarity
(fetch-payment-record (study-identifier uint) 
                      (participant-address principal) 
                      (payment-sequence uint))
```
Retrieves payment history for audit purposes.

**Returns:** (optional payment-record) - Payment details or none

### verify-participant-enrollment
```clarity
(verify-participant-enrollment (study-identifier uint) (participant-address principal))
```
Checks if a principal is currently enrolled in a study.

**Returns:** bool - True if enrolled, false otherwise

### calculate-enrollment-capacity
```clarity
(calculate-enrollment-capacity (study-identifier uint))
```
Returns current enrollment metrics including remaining capacity.

**Returns:** (response {current-enrollment, maximum-capacity, remaining-slots} uint)

### calculate-budget-status
```clarity
(calculate-budget-status (study-identifier uint))
```
Returns current budget status including total allocation and expenditure.

**Returns:** (response {total-allocated, remaining-funds, expenditure-to-date} uint)

## Error Codes

### Authorization and Access Control
- ERR-UNAUTHORIZED-ACCESS (u100): Unauthorized to perform action
- ERR-INVALID-TRIAL-ID (u117): Invalid trial identifier
- ERR-INVALID-INPUT (u116): Invalid input parameter

### Trial Lifecycle
- ERR-TRIAL-NOT-FOUND (u101): Trial does not exist
- ERR-TRIAL-ALREADY-EXISTS (u102): Trial already created
- ERR-TRIAL-NOT-ACTIVE (u103): Trial is not in active state
- ERR-TRIAL-ALREADY-ACTIVE (u104): Trial is already active
- ERR-INVALID-TRIAL-STATUS (u107): Invalid status transition
- ERR-TRIAL-CAPACITY-EXCEEDED (u113): Enrollment capacity exceeded
- ERR-INVALID-TRIAL-DURATION (u114): Invalid trial duration

### Participant Management
- ERR-PARTICIPANT-NOT-FOUND (u105): Participant not enrolled
- ERR-PARTICIPANT-ALREADY-ENROLLED (u106): Participant already enrolled
- ERR-PARTICIPANT-NOT-ELIGIBLE (u115): Participant not eligible

### Financial Operations
- ERR-INSUFFICIENT-FUNDS (u108): Insufficient budget for operation
- ERR-PAYMENT-ALREADY-PROCESSED (u109): Payment already completed
- ERR-INVALID-PAYMENT-AMOUNT (u112): Invalid payment amount

### Data Collection
- ERR-INVALID-DATA-TYPE (u110): Invalid data category
- ERR-DATA-ALREADY-SUBMITTED (u111): Data already submitted

## Constants and Limits

### String Length Limits
- MAX-TITLE-LENGTH: 256 ASCII characters
- MAX-DESCRIPTION-LENGTH: 1024 ASCII characters
- MAX-REASON-LENGTH: 256 ASCII characters
- MIN-TITLE-LENGTH: 1 character
- MIN-DESCRIPTION-LENGTH: 1 character

### Operational Limits
- MAX-PARTICIPANTS-LIMIT: 10,000 participants
- MAX-DURATION-BLOCKS: 1,000,000 blocks

## Usage Examples

### Creating a New Clinical Trial

```clarity
(contract-call? .clinical-trial-manager create-research-study
  "Phase II Diabetes Medication Study"
  "A 12-week randomized controlled trial evaluating the efficacy of new diabetes medication"
  u100  ;; max enrollment
  u50   ;; enrollment compensation (50 STX)
  u25   ;; visit compensation (25 STX per visit)
  u100  ;; completion compensation (100 STX)
  u6    ;; required visits
  u25000 ;; total budget (25,000 STX)
  u50000 ;; duration (approximately 1 year)
)
```

### Participant Enrollment

```clarity
;; Researcher activates recruitment
(contract-call? .clinical-trial-manager initiate-participant-recruitment u1)

;; Participant enrolls
(contract-call? .clinical-trial-manager register-study-participant u1)
```

### Data Submission and Verification

```clarity
;; Participant submits clinical data
(contract-call? .clinical-trial-manager submit-clinical-data
  u1                ;; study ID
  u1                ;; baseline data
  0x1234567890...   ;; SHA-256 hash of data
)

;; Researcher verifies the submission
(contract-call? .clinical-trial-manager authenticate-clinical-submission
  u1                          ;; study ID
  'ST1PARTICIPANT...          ;; participant address
  u1                          ;; baseline data
  u1                          ;; submission sequence
)
```

### Recording Visit Completion

```clarity
(contract-call? .clinical-trial-manager record-visit-completion
  u1                          ;; study ID
  'ST1PARTICIPANT...          ;; participant address
)
```

## Security Considerations

### Access Control
- Only the principal investigator can manage their trials
- Only enrolled participants can submit data
- Contract owner has emergency cancellation privileges
- All authorization checks are enforced before state changes

### Data Integrity
- Clinical data is stored as cryptographic hashes
- Submission verification prevents data tampering
- All transactions are immutable once recorded
- Audit trail maintained for all operations

### Financial Security
- Budget validation prevents overspending
- Duplicate payment prevention
- Automatic fund allocation tracking
- Transparent payment history

## Deployment

The contract is deployed on the Stacks blockchain and can be interacted with using:
- Stacks CLI
- Web3 libraries (stacks.js)
- Hiro Wallet
- Block explorers

## Contract Owner Privileges

The contract deployer (contract-owner) has the following special privileges:
- Emergency cancellation of any trial (execute-emergency-cancellation)
- No other administrative functions beyond emergency controls

## Best Practices

### For Researchers
1. Thoroughly test trial parameters before deployment
2. Ensure adequate budget allocation for all participants
3. Set realistic enrollment targets and timelines
4. Verify all data submissions promptly
5. Communicate clearly with participants about requirements

### For Participants
1. Review trial details before enrollment
2. Submit data accurately and on time
3. Complete all required visits for full compensation
4. Provide withdrawal justification if exiting early
5. Keep records of all submission hashes

### For Auditors
1. Use read-only functions to verify trial integrity
2. Cross-reference payment records with participant data
3. Validate budget allocations and expenditures
4. Monitor trial status transitions
5. Review data verification patterns

## Limitations

- Maximum of 10,000 participants per trial
- Fixed compensation rates throughout trial
- No modification of trial parameters once created
- Limited to on-chain payment processing
- Data stored as hashes only (actual data off-chain)