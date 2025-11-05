(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-status (err u102))

(define-map labor-contracts
  uint
  {
    union-name: (string-ascii 100),
    agency: (string-ascii 100),
    contract-type: (string-ascii 50),
    start-date: uint,
    expiration-date: uint,
    status: (string-ascii 30),
    total-members: uint
  }
)

(define-map bargaining-sessions
  { contract-id: uint, session-id: uint }
  {
    session-date: uint,
    issues-discussed: (string-ascii 250),
    union-proposals: (string-ascii 200),
    management-response: (string-ascii 200),
    progress-status: (string-ascii 30)
  }
)

(define-map grievances
  { contract-id: uint, grievance-id: uint }
  {
    filed-date: uint,
    grievance-type: (string-ascii 80),
    description: (string-ascii 300),
    resolution-status: (string-ascii 30),
    resolved-date: (optional uint)
  }
)

(define-map arbitration-cases
  uint
  {
    contract-id: uint,
    filed-date: uint,
    arbitrator: (string-ascii 100),
    issue-summary: (string-ascii 250),
    decision: (optional (string-ascii 200)),
    decision-date: (optional uint)
  }
)

(define-data-var contract-counter uint u0)
(define-data-var arbitration-counter uint u0)

(define-public (create-labor-contract
  (union-name (string-ascii 100))
  (agency (string-ascii 100))
  (contract-type (string-ascii 50))
  (start-date uint)
  (expiration uint)
  (members uint))
  (let ((contract-id (+ (var-get contract-counter) u1)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set labor-contracts contract-id {
      union-name: union-name,
      agency: agency,
      contract-type: contract-type,
      start-date: start-date,
      expiration-date: expiration,
      status: "active",
      total-members: members
    })
    (var-set contract-counter contract-id)
    (ok contract-id)
  )
)

(define-public (record-bargaining-session
  (contract-id uint)
  (session-id uint)
  (session-date uint)
  (issues (string-ascii 250))
  (union-prop (string-ascii 200))
  (mgmt-resp (string-ascii 200))
  (progress (string-ascii 30)))
  (let ((labor-contract (unwrap! (map-get? labor-contracts contract-id) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set bargaining-sessions
      { contract-id: contract-id, session-id: session-id }
      {
        session-date: session-date,
        issues-discussed: issues,
        union-proposals: union-prop,
        management-response: mgmt-resp,
        progress-status: progress
      }
    ))
  )
)

(define-public (file-grievance
  (contract-id uint)
  (grievance-id uint)
  (filed-date uint)
  (grievance-type (string-ascii 80))
  (description (string-ascii 300)))
  (let ((labor-contract (unwrap! (map-get? labor-contracts contract-id) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set grievances
      { contract-id: contract-id, grievance-id: grievance-id }
      {
        filed-date: filed-date,
        grievance-type: grievance-type,
        description: description,
        resolution-status: "open",
        resolved-date: none
      }
    ))
  )
)

(define-public (resolve-grievance
  (contract-id uint)
  (grievance-id uint)
  (resolved-date uint))
  (let (
    (grievance (unwrap! (map-get? grievances { contract-id: contract-id, grievance-id: grievance-id }) err-not-found))
    (labor-contract (unwrap! (map-get? labor-contracts contract-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set grievances
      { contract-id: contract-id, grievance-id: grievance-id }
      (merge grievance { resolution-status: "resolved", resolved-date: (some resolved-date) })
    ))
  )
)

(define-public (initiate-arbitration
  (contract-id uint)
  (filed-date uint)
  (arbitrator (string-ascii 100))
  (issue-summary (string-ascii 250)))
  (let (
    (arbitration-id (+ (var-get arbitration-counter) u1))
    (labor-contract (unwrap! (map-get? labor-contracts contract-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set arbitration-cases arbitration-id {
      contract-id: contract-id,
      filed-date: filed-date,
      arbitrator: arbitrator,
      issue-summary: issue-summary,
      decision: none,
      decision-date: none
    })
    (var-set arbitration-counter arbitration-id)
    (ok arbitration-id)
  )
)

(define-read-only (get-contract (contract-id uint))
  (map-get? labor-contracts contract-id)
)

(define-read-only (get-bargaining-session (contract-id uint) (session-id uint))
  (map-get? bargaining-sessions { contract-id: contract-id, session-id: session-id })
)

(define-read-only (get-grievance (contract-id uint) (grievance-id uint))
  (map-get? grievances { contract-id: contract-id, grievance-id: grievance-id })
)

(define-read-only (get-arbitration (arbitration-id uint))
  (map-get? arbitration-cases arbitration-id)
)
