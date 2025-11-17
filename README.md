# Calendar-Double-Booking-Accountability-Obfuscator

This project is a Clarity smart-contract suite designed to make overlapping calendar commitments look intentional, well-managed, and socially acceptable.

It is implemented as a Clarinet project and contains two on-chain contracts:

- `polite-decline-generator` – generates friendly, context-aware decline messages for meetings you can no longer attend.
- `quantum-availability-simulator` – models your availability as a quantum superposition, letting you appear both free and busy until the last responsible moment.

## High-Level Idea

Modern calendars make it easy to accept too many meetings. This project embraces that chaos and provides on-chain tools to:

1. Track commitment metadata (titles, time windows, and status).
2. Offer pre-packaged, polite decline text strings you can reference from off-chain tools.
3. Represent availability windows in a way that lets clients choose how to interpret them (optimistically or pessimistically).

The contracts here are intentionally self-contained and do **not** use cross-contract calls or traits, to keep the architecture simple and auditable.

## Components

### 1. `polite-decline-generator`

This contract focuses on message composition and basic accountability metadata.

It provides:

- A small library of message templates encoded on-chain.
- Public functions for generating decline messages that combine:
  - A short free-form reason.
  - The meeting label.
  - Optional follow-up actions (like proposing an alternative time window).
- Read-only functions to inspect saved declines for a given principal.

Typical usage pattern:

1. A client looks up a pre-existing decline or asks the contract to compose a fresh one.
2. The off-chain UI copies the generated text into an email, DM, or calendar response.

### 2. `quantum-availability-simulator`

This contract models your schedule as a set of **commitment windows** and lets consumers read a simplified view of your availability.

It provides:

- Storage for commitments with:
  - Start and end times (as `uint` timestamps).
  - A short label (meeting title or context).
  - A status indicating whether it is still in superposition or has been observed.
- Public functions to add commitments and finalize them.
- Read-only helpers to:
  - List all commitments for a principal.
  - Compute a coarse-grained availability state (e.g. "busy", "free", or "quantum") in a queried window.

No other contracts are called; this contract is standalone and only manages its own data.

## Development and Workflow

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed and available on your PATH.
- Git and GitHub CLI (`gh`) installed and authenticated.

### Project Layout

- `Clarinet.toml` – Clarinet configuration for this project.
- `contracts/` – Contains Clarity smart contracts (.clar files).
- `tests/` – JavaScript/TypeScript tests scaffolded by Clarinet.
- `settings/` – Network configuration for Devnet, Testnet, and Mainnet.
- `package.json` – Node.js project configuration for tests and tooling.

### Basic Commands

From the project root:

- **Check contracts:**

  ```bash path=null start=null
  clarinet check
  ```

  This runs a Clarity type and syntax check across all contracts referenced in `Clarinet.toml`.

- **Run tests (if any are added):**

  ```bash path=null start=null
  npm test
  ```

### Branching Model

- `main` – Contains the Clarinet project initialization and documentation (including this `README.md`).
- `development` – Contains the actual contract implementations and ongoing work.

All contract code lives and evolves on `development` and is promoted to `main` via pull requests.

## Security and Limitations

- These contracts are purely illustrative and **not** audited.
- They are designed to model social behavior (like declining meetings) rather than control real funds.
- There are no cross-contract calls or trait references, keeping the dependency surface small.

Use this project as a reference or starting point for experimenting with Clarity and Clarinet around calendar-like scheduling logic and on-chain messaging.