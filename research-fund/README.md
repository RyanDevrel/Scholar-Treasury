# Milestone Grants

## Overview

Milestone Grants is a transparent research grant management system built for the **Scholar Treasury** platform. This smart contract revolutionizes research funding by implementing milestone-based disbursements, peer review processes, and complete transparency in fund allocation. Researchers receive funding incrementally as they prove progress, while funders maintain oversight and accountability.

## Use Case

Traditional research grants suffer from:
- **Lack of transparency** in fund allocation
- **No accountability** for milestone completion
- **Delayed disbursements** due to bureaucracy
- **Limited tracking** of research progress
- **Trust issues** between funders and researchers

Milestone Grants solves these problems by:
- **Smart contract automation** - Instant disbursement upon milestone approval
- **Transparent tracking** - All applications, milestones, and payments on-chain
- **Peer review system** - Designated reviewers approve grants and milestones
- **Progress-based funding** - Researchers get paid as they achieve goals
- **Immutable records** - Permanent proof of research funding and completion

## Key Features

### Grant Application System
- Researchers submit detailed grant proposals
- Include title, description, institution, and research field
- Define total funding amount needed
- Track application status (pending, approved, rejected, active, completed)

### Milestone-Based Funding
- Break large grants into smaller, achievable milestones
- Set individual budgets and deadlines for each milestone
- Submit proof of completion (document hashes)
- Automatic disbursement upon approval
- Flexible milestone structure per grant

### Peer Review Process
- Designated reviewers evaluate applications
- Review and approve/reject milestone completions
- Multi-stakeholder verification system
- Transparent reviewer actions on-chain

### Fund Pool Management
- Owner manages total grant pool funding
- Track available funds vs. disbursed amounts
- Prevent overspending through validation
- Real-time visibility of fund allocation

### Researcher Analytics
- Track total grants per researcher
- Monitor active vs. completed grants
- Calculate total funding received
- Build research reputation on-chain

## Grant Lifecycle

1. **Application**: Researcher submits grant proposal with details
2. **Milestone Definition**: Researcher adds milestones with budgets and deadlines
3. **Review**: Designated reviewer evaluates and approves/rejects application
4. **Active Phase**: Grant status changes to active upon approval
5. **Milestone Work**: Researcher completes work and submits proof
6. **Milestone Review**: Reviewer verifies completion and approves
7. **Disbursement**: Funds automatically released to researcher
8. **Completion**: Grant marked complete when all milestones approved

## Technical Details

**Status Codes:**
- Grant Status: Pending (0), Approved (1), Active (2), Completed (3), Rejected (4)
- Milestone Status: Pending (0), Submitted (1), Approved (2), Rejected (3)

**Key Validations:**
- Milestones cannot exceed total grant amount
- Only approved grants can have milestones completed
- Reviewers required for all approvals
- Sufficient pool funds required for approvals
- Only researchers can manage their own grants

## Usage Examples

### Submit Grant Application
```clarity
(contract-call? .milestone-grants submit-grant-application
  "AI for Climate Change Prediction"
  u"Developing machine learning models to predict climate patterns and extreme weather events using satellite data"
  u1000000 ;; Total funding requested
  "Stanford University"
  "Climate Science")
;; Returns: (ok u1) - Grant ID
```

### Add Milestones to Grant
```clarity
;; Milestone 1: Data Collection
(contract-call? .milestone-grants add-milestone
  u1 ;; Grant ID
  u"Collect and process 10 years of satellite climate data"
  u300000 ;; 30% of total
  u8640) ;; Deadline in blocks (~60 days)

;; Milestone 2: Model Development
(contract-call? .milestone-grants add-milestone
  u1
  u"Develop and train ML prediction models"
  u400000 ;; 40% of total
  u17280) ;; ~120 days

;; Milestone 3: Validation
(contract-call? .milestone-grants add-milestone
  u1
  u"Validate models and publish results"
  u300000 ;; 30% of total
  u25920) ;; ~180 days
```

### Approve Grant (Reviewers)
```clarity
(contract-call? .milestone-grants approve-grant u1)
;; Returns: (ok true)
```

### Submit Milestone Completion Proof
```clarity
(contract-call? .milestone-grants submit-milestone-proof 
  u1 ;; Grant ID
  u0 ;; Milestone ID
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef) ;; Document hash
;; Returns: (ok true)
```

### Approve Milestone (Reviewers)
```clarity
(contract-call? .milestone-grants approve-milestone u1 u0)
;; Returns: (ok u300000) - Amount disbursed
```

### Check Grant Progress
```clarity
(contract-call? .milestone-grants get-grant-progress u1)
;; Returns: { total-amount: u1000000, disbursed: u300000, remaining: u700000, percentage: u30, status: u2 }
```

### View Researcher Statistics
```clarity
(contract-call? .milestone-grants get-researcher-stats 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
;; Returns: { total-grants: u3, active-grants: u1, completed-grants: u2, total-received: u2500000 }
```

### Check Platform Statistics
```clarity
(contract-call? .milestone-grants get-platform-stats)
;; Returns: { total-pool: u5000000, total-disbursed: u2500000, total-grants: u15 }
```

## Admin Functions

**Owner-only operations:**
- `add-reviewer`: Designate trusted reviewers for grant evaluation
- `remove-reviewer`: Revoke reviewer privileges
- `fund-grants-pool`: Add funds to the grant pool

**Reviewer operations:**
- `approve-grant`: Approve pending grant applications
- `reject-grant`: Reject grant applications
- `approve-milestone`: Approve completed milestones and trigger disbursement

**Researcher operations:**
- `submit-grant-application`: Apply for research funding
- `add-milestone`: Define project milestones
- `submit-milestone-proof`: Provide evidence of milestone completion

## Error Codes

- `u100` - Owner-only operation
- `u101` - Grant/milestone not found
- `u102` - Unauthorized action
- `u103` - Invalid amount
- `u104` - Invalid status for operation
- `u105` - Milestone not complete
- `u106` - Insufficient funds in pool
- `u107` - Grant already approved

## Security Features

- **Role-Based Access**: Owner, reviewers, and researchers have distinct permissions
- **Status Validation**: Operations only allowed in appropriate grant/milestone states
- **Fund Protection**: Cannot approve more than available in pool
- **Ownership Checks**: Researchers can only modify their own grants
- **Reviewer Verification**: Only designated reviewers can approve grants/milestones
- **Immutable Proofs**: Milestone submissions stored as hashes on-chain

## Transparency Benefits

### For Funders
- Real-time visibility of fund allocation
- Track progress of all research projects
- Verify milestone completion before payment
- Build trust through immutable records

### For Researchers
- Clear expectations and deliverables
- Faster payment upon milestone completion
- Build reputation through on-chain history
- Transparent evaluation process

### For Research Community
- Public record of funded research
- Prevent duplicate funding
- Share best practices in milestone structuring
- Collaborative peer review

## Repository Structure

```
research-fund/
├── contracts/
│   └── milestone-grants.clar
├── tests/
│   └── milestone-grants_test.ts
└── README.md
```

## Competition Submission Highlights

This contract demonstrates:

1. **Real-world Impact** - Addresses actual problems in research funding
2. **Complex Workflow** - Multi-stage process with different roles
3. **State Management** - Tracks grants, milestones, researchers, and reviewers
4. **Trust Mechanism** - Decentralized peer review system
5. **Financial Logic** - Secure fund management and disbursement
6. **Scalability** - Efficient data structures for many grants
7. **Transparency** - All actions recorded permanently on-chain
8. **Access Control** - Sophisticated permission system

## Benefits of Blockchain Implementation

- **Eliminates bureaucracy** - Smart contracts automate approval and payment
- **Reduces fraud** - Immutable records prevent manipulation
- **Increases speed** - Instant disbursement upon milestone approval
- **Builds trust** - Transparent process visible to all stakeholders
- **Enables auditing** - Complete history of all grants and payments
- **Global accessibility** - Researchers worldwide can apply

## Future Enhancements

Potential additions:
- Multi-signature approvals for large grants
- Automatic milestone deadline tracking
- Grant amendment proposals
- Collaborative grants with multiple institutions
- Reputation scoring for researchers
- NFT certificates for completed research
- Integration with academic publishing platforms
- Anonymous peer review options