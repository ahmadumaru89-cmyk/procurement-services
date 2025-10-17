# Procurement Services

Smart contract system that enables comprehensive procurement management for service companies handling vendor relationships and contract negotiations.

## What This Does

Handles the core logic for vendor registration, contract negotiation workflows, purchase order processing, and supplier performance evaluation. The contract manages five interconnected data structures: vendors for supplier information, negotiations for term discussions, contracts for formal agreements, purchase-orders for transaction processing, and supplier-performance for quality tracking.

Key functions include register-vendor for onboarding suppliers, start-negotiation and finalize-negotiation for contract discussions, create-purchase-order for processing transactions, and evaluate-supplier-performance for quality assessment. Each operation implements proper authorization checks and business logic validation.

## Future Enhancements

The implementation uses Clarity maps for efficient data management and stacks-block-height for precise timestamp tracking. Built with extensibility in mind to support complex procurement workflows and multi-party vendor relationships.
