# Calendar Double-Booking Contracts

## Summary

This pull request introduces two standalone Clarity contracts that formalize how overlapping calendar commitments are declined and how ambiguous availability is represented on-chain.

- `polite-decline-generator` produces structured, polite decline messages and stores them per principal.
- `quantum-availability-simulator` tracks time-bounded commitments and exposes a simple availability state per commitment.

## Changes

### Smart Contracts

1. **`polite-decline-generator`**
   - Stores decline entries keyed by `(sender, id)` with meeting title, reason, optional follow-up text, and template id.
   - Provides a small catalog of text templates for common decline scenarios (apology, reschedule, focus, generic conflict).
   - Exposes public functions to:
     - Create a new decline entry and receive a fully composed message.
     - Update the reason and follow-up text for an existing decline owned by the caller.
     - Fetch a caller-scoped decline and a helper that returns both the raw record and composed message.
   - Does not perform any cross-contract calls or use traits; all behavior is encapsulated in this contract.

2. **`quantum-availability-simulator`**
   - Models commitments with `starts-at`, `ends-at`, a short label, and a status string.
   - Supports three statuses: `"quantum"`, `"busy"`, and `"cancelled"`.
   - Provides public entrypoints to:
     - Create a new quantum (unobserved) commitment for the caller.
     - Finalize a commitment into a definite busy slot.
     - Cancel a commitment so it no longer blocks availability.
   - Offers read-only helpers to:
     - Retrieve a caller’s commitment by id with error signaling when not found.
     - Summarize availability for a specific commitment (`"free" | "busy" | "quantum"`).

### Configuration

- `Clarinet.toml` updated to register both contracts with Clarity 3 settings and the existing analysis configuration.
- Existing `package.json` retained for Clarinet’s TypeScript test scaffold; no additional dependencies are required for these contracts.

## Testing

- `clarinet check` passes for both contracts, validating syntax and type safety under the current Clarinet configuration.

## Notes

- There are no cross-contract calls and no trait definitions; each contract is self-contained.
- The contracts are designed as illustrative building blocks for calendar-like workflows, not as audited production code.
- Future enhancements could add richer status enums, batched availability queries, and stricter validation around input ranges.