;; title: quantum-availability-simulator
;; version: 1.0.0
;; summary: Model calendar commitments as quantum availability windows.
;; description: |
;;   This contract stores time-bounded commitments for principals and exposes a
;;   simplified view of their availability. Each commitment starts in a
;;   "quantum" state and can later be observed (finalized) as confirmed busy.

;; -----------------------------------------------------------------------------
;; DATA DEFINITIONS
;; -----------------------------------------------------------------------------

(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-UNAUTHORIZED (err u401))

;; A commitment represents a reserved window on the calendar.
(define-map commitments
  { owner: principal, id: uint }
  {
    starts-at: uint,
    ends-at: uint,
    label: (string-ascii 64),
    status: (string-ascii 16)
  }
)

(define-data-var next-commitment-id uint u1)

;; Valid status values:
;; - "quantum"  : commitment exists but has not been observed.
;; - "busy"     : commitment is finalized; slot is definitely occupied.
;; - "cancelled": commitment was cancelled and should be ignored by readers.

(define-constant STATUS-QUANTUM "quantum")
(define-constant STATUS-BUSY "busy")
(define-constant STATUS-CANCELLED "cancelled")

;; -----------------------------------------------------------------------------
;; PRIVATE HELPERS
;; -----------------------------------------------------------------------------

(define-private (next-id)
  (let ((current (var-get next-commitment-id)))
    (begin
      (var-set next-commitment-id (+ current u1))
      current)))

(define-read-only (load-commitment (owner principal) (id uint))
  (map-get? commitments { owner: owner, id: id })
)

(define-private (overlaps?
    (query-start uint)
    (query-end uint)
    (slot-start uint)
    (slot-end uint)
  )
  (and (< slot-start query-end) (< query-start slot-end)))

;; -----------------------------------------------------------------------------
;; PUBLIC FUNCTIONS
;; -----------------------------------------------------------------------------

;; Create a new quantum commitment for the sender.

(define-public (create-commitment
    (starts-at uint)
    (ends-at uint)
    (label (string-ascii 64))
  )
  (begin
    (asserts! (< starts-at ends-at) (err u400))
    (let ((id (next-id)))
      (map-set commitments
        { owner: tx-sender, id: id }
        {
          starts-at: starts-at,
          ends-at: ends-at,
          label: label,
          status: STATUS-QUANTUM
        }
      )
      (ok id)))
)

;; Finalize a commitment into a definite busy slot.

(define-public (finalize-commitment (id uint))
  (let ((owner tx-sender))
    (match (load-commitment owner id)
      existing
        (begin
          (map-set commitments
            { owner: owner, id: id }
            {
              starts-at: (get starts-at existing),
              ends-at: (get ends-at existing),
              label: (get label existing),
              status: STATUS-BUSY
            }
          )
          (ok true)
        )
      ERR-NOT-FOUND))
)

;; Cancel a commitment entirely.

(define-public (cancel-commitment (id uint))
  (let ((owner tx-sender))
    (match (load-commitment owner id)
      existing
        (begin
          (map-set commitments
            { owner: owner, id: id }
            {
              starts-at: (get starts-at existing),
              ends-at: (get ends-at existing),
              label: (get label existing),
              status: STATUS-CANCELLED
            }
          )
          (ok true)
        )
      ERR-NOT-FOUND))
)

;; -----------------------------------------------------------------------------
;; READ-ONLY INSPECTION
;; -----------------------------------------------------------------------------

;; Return the raw stored commitment for the caller.

(define-read-only (get-my-commitment (id uint))
  (let ((owner tx-sender))
    (match (load-commitment owner id)
      entry (ok entry)
      ERR-NOT-FOUND))
)

;; Compute a coarse availability state for a single commitment owned by the
;; caller. This avoids recursion while still exposing a simple summary:
;; - "free"       : the commitment is cancelled or not found
;; - "busy"       : the commitment is finalized as busy
;; - "quantum"    : the commitment exists in a quantum state

(define-read-only (availability-for-commitment (id uint))
  (let ((owner tx-sender))
    (match (load-commitment owner id)
      entry
        (let ((status (get status entry)))
          (if (is-eq status STATUS-BUSY)
              (ok "busy")
              (if (is-eq status STATUS-QUANTUM)
                  (ok "quantum")
                  (ok "free"))))
      (ok "free")))
)
