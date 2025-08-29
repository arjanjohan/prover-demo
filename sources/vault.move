module prover_demo::vault {
    use std::signer;
    use std::option::{Self, Option};
    use aptos_framework::fungible_asset::{Metadata};
    use aptos_framework::object::{Self, ExtendRef, Object, ObjectGroup};
    use aptos_framework::primary_fungible_store;
    use prover_demo::fa_coin;

    /// Constants
    const U64_MAX: u64 = 18446744073709551615;

    /// Error codes

    // Not authorized
    const ENOT_AUTHORIZED: u64 = 1;
    // Insufficient balance
    const EINSUFFICIENT_BALANCE: u64 = 2;
    // Invalid amount
    const EINVALID_AMOUNT: u64 = 3;
    // Vault not found
    const EVAULT_NOT_FOUND: u64 = 4;
    // Vault already exists
    const EVAULT_ALREADY_EXISTS: u64 = 5;

    // Represents a vault that can hold FA coins
    #[resource_group_member(group = ObjectGroup)]
    struct Vault has key {
        /// Metadata of the vault
        metadata: Object<Metadata>,
        /// Total assets in the vault (both idle and in strategy)
        total_assets: u64,
        /// Assets currently in the vault (not in strategy)
        idle_assets: u64,
        /// Optional strategy address where assets can be deployed
        strategy: Option<address>,
        /// The owner/manager of the vault
        manager: address
    }

    #[resource_group_member(group = ObjectGroup)]
    struct VaultController has key {
        extend_ref: ExtendRef
    }

    public entry fun create_vault(account: &signer, metadata: Object<Metadata>) {
        create_vault_internal(account, metadata);
    }

    /// Initialize a new vault
    fun create_vault_internal(account: &signer, metadata: Object<Metadata>) : Object<Vault> {
        let account_addr = signer::address_of(account);

        let constructor_ref = object::create_sticky_object(account_addr);
        let extend_ref = object::generate_extend_ref(&constructor_ref);
        let vault_signer = object::generate_signer(&constructor_ref);

        // Create vault with no initial strategy
        let vault = Vault {
            metadata,
            total_assets: 0,
            idle_assets: 0,
            strategy: option::none(),
            manager: account_addr
        };
        let vault_controller = VaultController { extend_ref };

        move_to(&vault_signer, vault);
        move_to(&vault_signer, vault_controller);

        // Ensure FA store exists for this vault
        primary_fungible_store::ensure_primary_store_exists(
            account_addr,
            fa_coin::get_metadata()
        );

        let vault = object::object_from_constructor_ref<Vault>(&constructor_ref);
        vault
    }

    /// Deposit assets into the vault
    public entry fun deposit(
        account: &signer,
        vault: Object<Vault>,
        amount: u64
    ) acquires Vault {
        assert!(amount > 0, EINVALID_AMOUNT);

        let vault_addr = object::object_address(&vault);

        let vault_ref = borrow_global_mut<Vault>(vault_addr);

        if (vault_ref.strategy == option::none()) {
            // Transfer assets from depositor to vault
            primary_fungible_store::transfer(
                account,
                fa_coin::get_metadata(),
                vault_addr,
                amount
            );
            vault_ref.idle_assets = vault_ref.idle_assets + amount;
        } else {
            // Transfer assets from depositor to strategy
            primary_fungible_store::transfer(
                account,
                fa_coin::get_metadata(),
                *option::borrow(&vault_ref.strategy),
                amount
            );
        };

        // // Update vault state
        vault_ref.total_assets = vault_ref.total_assets + amount;
    }

    /// Withdraw assets from the vault
    public entry fun withdraw(
        account: &signer,
        vault_addr: address,
        amount: u64
    ) acquires Vault, VaultController {
        assert!(amount > 0, EINVALID_AMOUNT);

        let vault = borrow_global_mut<Vault>(vault_addr);
        assert!(vault.idle_assets >= amount, EINSUFFICIENT_BALANCE);

        let account_addr = signer::address_of(account);
        assert!(
            account_addr == vault.manager,
            ENOT_AUTHORIZED
        );

        let vault_controller = borrow_global_mut<VaultController>(vault_addr);
        let vault_signer = object::generate_signer_for_extending(&vault_controller.extend_ref);
        // Transfer assets from vault to withdrawer
        primary_fungible_store::transfer(
            &vault_signer,
            fa_coin::get_metadata(),
            account_addr,
            amount
        );

        // Update vault state
        vault.total_assets = vault.total_assets - amount;
        vault.idle_assets = vault.idle_assets - amount;
    }

    /// Set or update the strategy address
    public entry fun set_strategy(
        account: &signer,
        vault_addr: address,
        strategy: address
    ) acquires Vault {
        let vault = borrow_global_mut<Vault>(vault_addr);
        assert!(signer::address_of(account) == vault.manager, ENOT_AUTHORIZED);

        vault.strategy = option::some(strategy);
    }

    #[view]
    public fun get_metadata(vault_addr: address) : Object<Metadata> acquires Vault {
        let vault = borrow_global<Vault>(vault_addr);
        vault.metadata
    }

    #[test_only]
    public fun create_vault_for_test(account: &signer, metadata: Object<Metadata>) : Object<Vault> {
        create_vault_internal(account, metadata)
    }
}