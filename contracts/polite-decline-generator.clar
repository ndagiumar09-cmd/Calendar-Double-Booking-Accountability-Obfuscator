;; title: polite-decline-generator
;; version: 1.0.0
;; summary: Generate polite decline messages for overlapping commitments.
;; description: |
;;   This contract stores and composes friendly decline messages for meetings
;;   that a principal can no longer attend. Messages are assembled from simple
;;   on-chain templates and lightweight metadata about the declined commitment.

;; -----------------------------------------------------------------------------
;; DATA DEFINITIONS
;; -----------------------------------------------------------------------------

(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-UNAUTHORIZED (err u401))

;; Each decline message is stored with a numeric id that is unique per sender.
;; The composite key is (sender, id).

(define-data-var next-id uint u1)

(define-map declines
  { sender: principal, id: uint }
  {
    meeting-title: (string-ascii 64),
    reason: (string-ascii 128),
    followup: (optional (string-ascii 128)),
    template-id: uint
  }
)

;; A tiny catalogue of templates that can be referenced when composing a
;; decline message. These are intentionally simple; most nuance is provided
;; by the free-form "reason" and "followup" fields.

(define-constant TEMPLATE-APOLOGY
  "I'm so sorry, but I won't be able to make this meeting.")

(define-constant TEMPLATE-RESCHEDULE
  "I'm unable to attend at the scheduled time, but would love to reschedule.")

(define-constant TEMPLATE-FOCUS
  "I'm heads down on a conflicting priority and need to decline this slot.")

(define-constant TEMPLATE-GENERIC
  "I have a conflict at this time and need to step out of this meeting.")

;; -----------------------------------------------------------------------------
;; HELPERS
;; -----------------------------------------------------------------------------

(define-read-only (get-template (template-id uint))
  (if (is-eq template-id u1)
      TEMPLATE-APOLOGY
      (if (is-eq template-id u2)
          TEMPLATE-RESCHEDULE
          (if (is-eq template-id u3)
              TEMPLATE-FOCUS
              TEMPLATE-GENERIC)))
)

(define-private (next-decline-id)
  (let ((current (var-get next-id)))
    (begin
      (var-set next-id (+ current u1))
      current)))

;; Safely fetch a stored decline entry for a given sender/id pair as an option.

(define-read-only (get-decline
    (sender principal)
    (id uint)
  )
  (map-get? declines { sender: sender, id: id })
)

;; Build a composed message from a decline record and its template text.

(define-read-only (compose-message
    (meeting-title (string-ascii 64))
    (reason (string-ascii 128))
    (followup (optional (string-ascii 128)))
    (template (string-ascii 160))
  )
  (let (
        (base (concat template " "))
        (meeting-frag (concat "Regarding: " meeting-title))
        (reason-frag (concat " Reason: " reason))
        (with-followup
          (match followup
            follow (concat reason-frag (concat " Follow-up: " follow))
            reason-frag))
      )
    (concat base (concat meeting-frag with-followup)))
)

;; -----------------------------------------------------------------------------
;; PUBLIC FUNCTIONS
;; -----------------------------------------------------------------------------

;; Create and store a new decline entry for the tx-sender and return both the
;; id and the fully composed message text.

(define-public (create-decline
    (meeting-title (string-ascii 64))
    (reason (string-ascii 128))
    (followup (optional (string-ascii 128)))
    (template-id uint)
  )
  (let (
        (id (next-decline-id))
        (sender tx-sender)
        (template-text (get-template template-id))
      )
    (begin
      (map-set declines
        { sender: sender, id: id }
        {
          meeting-title: meeting-title,
          reason: reason,
          followup: followup,
          template-id: template-id
        }
      )
      (let ((composed (compose-message meeting-title reason followup template-text)))
        (ok { id: id, message: composed })
      )
    )
  )
)

;; Ids are scoped per-sender, so the caller must be the same principal that
;; originally created the decline in order to reference it.

(define-public (get-my-decline (id uint))
  (let ((sender tx-sender))
    (match (get-decline sender id)
      decline (ok decline)
      ERR-NOT-FOUND))
)

;; Update the free-form reason and followup text for one of the caller's
;; previously created declines.

(define-public (update-decline
    (id uint)
    (new-reason (string-ascii 128))
    (new-followup (optional (string-ascii 128)))
  )
  (let ((sender tx-sender))
    (match (get-decline sender id)
      existing
        (begin
          (map-set declines
            { sender: sender, id: id }
            {
              meeting-title: (get meeting-title existing),
              reason: new-reason,
              followup: new-followup,
              template-id: (get template-id existing)
            }
          )
          (ok true)
        )
      ERR-NOT-FOUND))
)

;; -----------------------------------------------------------------------------
;; READ-ONLY UTILITIES
;; -----------------------------------------------------------------------------

;; Convenience wrapper that returns both the raw stored record and the
;; composed message for a given id owned by the caller.

(define-read-only (get-my-decline-message (id uint))
  (let ((sender tx-sender))
    (match (get-decline sender id)
      record
        (let ((template-text (get-template (get template-id record))))
          (let ((composed
                  (compose-message
                    (get meeting-title record)
                    (get reason record)
                    (get followup record)
                    template-text)))
            (ok { raw: record, message: composed }))
      )
      ERR-NOT-FOUND))
)
