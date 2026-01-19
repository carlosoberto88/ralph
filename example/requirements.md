# Project Requirements: Grain Elevator Manager - Movement-Based Inventory

## 1. Overview
The goal is to migrate our current dual-write inventory system to a more reliable movement-based inventory system. Instead of having two sources of truth for inventory, we will calculate bin inventory by summing the quantities of all grain movements for that bin.

## 2. Key Features
- **Movement-Based Calculation:** The inventory for a given bin should be the sum of all its associated grain movements.
- **Traceability:** Every change in inventory must be traceable to a specific grain movement record.
- **Data Migration:** Existing inventory data needs to be migrated to the new system without data loss.
- **Performance:** Inventory calculations should be performant and not introduce significant latency.
- **Extensibility:** The system should be able to support new types of grain movements in the future without requiring changes to the core inventory calculation logic.

## 3. Technical Constraints
- The existing tech stack must be used: Next.js, TypeScript, Effect-TS, tRPC, Drizzle ORM, PostgreSQL.
- The existing tRPC API should not have any breaking changes.
- The solution should follow the existing architectural patterns of the application (e.g., service/repo pattern).

## 4. Scope
- **In Scope:**
  - Implementing the movement-based inventory calculation logic.
  - Migrating existing inventory data.
  - Refactoring existing code to use the new inventory system.
  - Ensuring all tests pass.
- **Out of Scope:**
  - Real-time inventory alerts.
  - Historical inventory snapshots.
  - Inventory reconciliation tools.
