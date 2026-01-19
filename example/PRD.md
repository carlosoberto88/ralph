# Grain Elevator Manager - Movement-Based Inventory System

## Overview

Migrate from dual-write inventory system to movement-based calculation. Calculate bin inventory from grain movement records (sum of quantities) instead of direct updates. Ensure every inventory change is traceable through grain movement records.

## Stack

- Next.js, TypeScript, Effect-TS, tRPC, Drizzle ORM, PostgreSQL

## Architecture Constraints

- **Maintain existing tRPC API compatibility** - don't break existing endpoints
- **Use Effect-TS architecture patterns** - follow existing service/repo patterns
- **Preserve existing test patterns** - keep test structure consistent
- **Support existing Bin and GrainMovement domain models**
- **Maintain backward compatibility during migration**

## Goals

- ✅ Calculate bin inventory from grain movement records (sum of quantities) instead of direct updates
- ✅ Ensure every inventory change is traceable through grain movement records
- ✅ Support future movement types (cleanup, departures, adjustments) without changing inventory logic
- ✅ Centralize inventory calculation logic for reuse across the system
- ✅ Preserve existing bin inventory values during migration
- ✅ Maintain performance with efficient inventory queries

## Non-Goals

- Real-time inventory alerts or notifications
- Historical inventory snapshots or time-series data
- Inventory reconciliation tools
- Multi-warehouse inventory management
- Inventory forecasting or analytics

## Key Requirements

**R1**: Bin inventory must equal the sum of all Grain Movement records for that bin

**R2**: Inventory values must remain consistent with what users expect to see in the UI

**R3**: Every change in a Bin's inventory must be explainable by one or more Grain Movement records

**R4**: No direct or manual inventory adjustments occur without a corresponding movement

**R5**: Existing Bins preserve their current inventory values after the change

**R6**: A clear initialization or migration strategy is applied for existing inventory

**R7**: Registering a reception creates a Grain Movement and updates the Bin inventory accordingly (via calculation)

**R8**: The solution supports future movement types (e.g. transfers, cleanups, departures) without changing inventory logic

**R9**: Inventory calculation performs efficiently and avoids double-counting

**R10**: Inventory logic is centralized and reused across the system

## Current Architecture Issues

The system currently uses a **dual-write pattern** where:
- Grain movements are recorded in `grain_movements` table
- Bin inventory is ALSO directly updated in `bins.totalWeight` column
- This causes potential inconsistencies and makes inventory changes untraceable

**Key files with issues:**
- `src/lib/repo/bin-repo.ts` - `applyWeightDelta` method directly updates `bins.totalWeight`
- `src/lib/services/ticket-service.ts` - `assignToBinEffect` calls BOTH movement service AND `binRepo.applyWeightDelta`
- `src/lib/repo/grain-movement-repo.ts` - Stores movements but doesn't aggregate inventory

## Implementation Tasks

### Phase 1: Add Movement-Based Inventory Calculation

- [ ] **S1**: Add `getInventoryByBinId` to GrainMovementRepo
  - Create centralized method to calculate bin inventory from movement records using SQL SUM aggregation
  - Files: `src/lib/repo/grain-movement-repo.ts`
  - Tests: `pnpm typecheck && pnpm test src/lib/repo/grain-movement-repo.test.ts`

- [ ] **S2**: Add `getBulkInventory` method for multiple bins
  - Support efficient batch inventory queries to avoid N+1 queries in list views
  - Files: `src/lib/repo/grain-movement-repo.ts`
  - Tests: `pnpm typecheck && pnpm test src/lib/repo/grain-movement-repo.test.ts`

- [ ] **S3**: Update BinRepo to use movement-based inventory
  - Replace direct `totalWeight` reads with calls to `GrainMovementRepo.getInventoryByBinId`
  - Files: `src/lib/repo/bin-repo.ts`
  - Tests: `pnpm typecheck && pnpm test src/lib/repo/bin-repo.test.ts`

### Phase 2: Migration Script for Existing Inventory

- [ ] **S4**: Create INITIALIZATION movement type in schema
  - Add new movement type to support migration of existing inventory values
  - Files: `src/lib/db/schema.ts`
  - Commands: `pnpm db:generate && pnpm db:migrate`
  - Tests: `pnpm typecheck`

- [ ] **S5**: Create migration script to generate initialization movements
  - For each bin with `totalWeight > 0`, create INITIALIZATION movement to preserve existing inventory
  - Files: `scripts/migrate-inventory-to-movements.ts`
  - Tests: `pnpm typecheck`

- [ ] **S6**: Run and verify migration script
  - Execute migration in development/staging
  - Commands: `pnpm tsx scripts/migrate-inventory-to-movements.ts`
  - Verify: Sum of movements equals original `totalWeight` for sample bins

### Phase 3: Remove Direct Inventory Updates

- [ ] **S7**: Remove `applyWeightDelta` from BinRepo
  - Eliminate direct `bin.totalWeight` updates to enforce movement-only writes
  - Files: `src/lib/repo/bin-repo.ts`
  - Tests: `pnpm typecheck && pnpm test src/lib/repo/bin-repo.test.ts`

- [ ] **S8**: Refactor TicketService to only create movements
  - Remove `binRepo.applyWeightDelta` call from ticket assignment flow
  - Files: `src/lib/services/ticket-service.ts`
  - Tests: `pnpm typecheck && pnpm test src/lib/services/ticket-service.test.ts`

- [ ] **S9**: Update BinWithOccupancy calculation
  - Ensure occupancy calculations use movement-based inventory
  - Files: `src/lib/repo/bin-repo.ts`, `src/lib/services/bin-service.ts`
  - Tests: `pnpm typecheck && pnpm test`

### Phase 4: Update tRPC Endpoints and Tests

- [ ] **S10**: Update bin list/detail tRPC endpoints
  - Ensure API responses reflect movement-based inventory calculations
  - Files: `src/trpc/routers/bins.ts`
  - Tests: `pnpm typecheck && pnpm test src/trpc/routers/bins.test.ts`

- [ ] **S11**: Update all bin-related tests
  - Ensure test suite validates that inventory changes are traceable through movements
  - Files: `src/lib/repo/bin-repo.test.ts`, `src/lib/services/bin-service.test.ts`, `src/lib/services/ticket-service.test.ts`
  - Tests: `pnpm test`

- [ ] **S12**: Add integration tests for movement scenarios
  - Cover end-to-end flows including reception registration, inventory queries
  - Files: `src/lib/services/ticket-service.test.ts`, `src/trpc/routers/bins.test.ts`
  - Tests: `pnpm test && pnpm test:coverage`

### Phase 5: Documentation and Final Validation

- [ ] **S13**: Add deprecation notice to `bins.totalWeight` column
  - Document that `totalWeight` is deprecated, keeping column for backward compatibility
  - Files: `src/lib/db/schema.ts`, `CLAUDE.md`
  - Tests: `pnpm typecheck`

- [ ] **S14**: Update CLAUDE.md with movement-based inventory patterns
  - Document the new inventory calculation approach and best practices
  - Files: `CLAUDE.md`

- [ ] **S15**: Run full test suite and verify acceptance criteria
  - Final validation that all requirements are met
  - Commands: `pnpm test && pnpm typecheck && pnpm lint && pnpm build`
  - Verify: All tests pass, no TypeScript errors, production build succeeds

## Acceptance Criteria

- ✅ Given a Bin with grain movements, When I view the bin inventory, Then the displayed inventory equals the sum of all movement quantities for that bin
- ✅ Given I register a reception for a ticket, When the reception is recorded, Then a RECEPTION movement is created and the bin inventory reflects the new quantity
- ✅ Given a Bin with existing inventory, When the migration runs, Then the current inventory value is preserved through initialization movements
- ✅ Given I view bin inventory in the UI, When movements exist, Then the displayed inventory matches the sum of movements
- ✅ Given I perform a transfer between bins, When the transfer is recorded, Then TRANSFER movements are created and both bin inventories are updated correctly
- ✅ Given I query bin inventory, When multiple bins are requested, Then the calculation performs efficiently without N+1 queries
- ✅ Given I attempt to update bin inventory directly, When the update is attempted, Then it fails or is prevented, requiring a movement record instead
- ✅ Given a Bin with no movements, When I view its inventory, Then it displays as zero or empty
- ✅ Given I add a new movement type (e.g., CLEANUP), When movements are created, Then inventory calculation works without code changes

## Migration Strategy

**Approach**: For each bin with existing `totalWeight`, create an INITIALIZATION movement with quantity equal to current `totalWeight`

**Preservation**: This ensures existing inventory values are preserved and traceable

**Rollback**: Initialization movements can be identified and removed if rollback is needed

## Performance Considerations

- Use SQL aggregation (SUM) for inventory calculation to avoid loading all movements
- Consider caching inventory values if performance becomes an issue
- Batch inventory calculations for multiple bins in a single query when possible

## Open Questions

- Should we deprecate the `bins.totalWeight` column or keep it for backward compatibility? → **Keep for backward compatibility**
- Do we need to maintain `bins.totalWeight` as a cached value for performance? → **Not initially, only if needed**
- How should we handle negative inventory scenarios? → **Prevent via validation**
- Should initialization movements be visible in movement history? → **Yes, but marked as system-generated**
- Do we need to support bulk inventory calculations for reporting? → **Yes, via `getBulkInventory`**
