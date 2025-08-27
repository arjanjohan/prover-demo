module prover_demo::vault {
    use std::signer;
    use std::option::{Self, Option};
    use aptos_framework::fungible_asset::{Self, FungibleAsset};
    use aptos_framework::object::{Self, Object};
    use aptos_framework::primary_fungible_store;
    use prover_demo::fa_coin;

    /// Error codes
    const ENOT_AUTHORIZED: u64 = 1;
    const EINSUFFICIENT_BALANCE: u64 = 2;
    const EINVALID_AMOUNT: u64 = 3;
    const EVAULT_NOT_FOUND: u64 = 4;
    const EVAULT_ALREADY_EXISTS: u64 = 5;

    /// Represents a vault that can hold FA coins
    struct Vault has key {
        /// Total assets in the vault (both idle and in strategy)
        total_assets: u64,
        /// Assets currently in the vault (not in strategy)
        idle_assets: u64,
        /// Optional strategy address where assets can be deployed
        strategy: Option<address>,
        /// The owner/manager of the vault
        manager: address
    }

    /// Initialize a new vault
    public entry fun create_vault(account: &signer) {
        let account_addr = signer::address_of(account);
        assert!(!exists<Vault>(account_addr), EVAULT_ALREADY_EXISTS);

        // Create vault with no initial strategy
        move_to(account, Vault {
            total_assets: 0,
            idle_assets: 0,
            strategy: option::none(),
            manager: account_addr
        });

        // Ensure FA store exists for this vault
        primary_fungible_store::ensure_primary_store_exists(
            account_addr,
            fa_coin::get_metadata()
        );
    }

    /// Deposit assets into the vault
    public entry fun deposit(
        account: &signer,
        vault_addr: address,
        amount: u64
    ) acquires Vault {
        assert!(amount > 0, EINVALID_AMOUNT);
        assert!(exists<Vault>(vault_addr), EVAULT_NOT_FOUND);

        let vault = borrow_global_mut<Vault>(vault_addr);

        if (vault.strategy == option::none()) {
            // Transfer assets from depositor to vault
            primary_fungible_store::transfer(
                account,
                fa_coin::get_metadata(),
                vault_addr,
                amount
            );
            vault.idle_assets = vault.idle_assets + amount;
        } else {
            // Transfer assets from depositor to strategy
            primary_fungible_store::transfer(
                account,
                fa_coin::get_metadata(),
                *option::borrow(&vault.strategy),
                amount
            );
        };

        // Update vault state
        vault.total_assets = vault.total_assets + amount;
    }

    /// Withdraw assets from the vault
    public entry fun withdraw(
        account: &signer,
        vault_addr: address,
        amount: u64
    ) acquires Vault {
        assert!(amount > 0, EINVALID_AMOUNT);
        assert!(exists<Vault>(vault_addr), EVAULT_NOT_FOUND);

        let vault = borrow_global_mut<Vault>(vault_addr);
        assert!(vault.idle_assets >= amount, EINSUFFICIENT_BALANCE);

        let account_addr = signer::address_of(account);
        assert!(
            account_addr == vault.manager,
            ENOT_AUTHORIZED
        );

        // // Transfer assets from vault to withdrawer
        // primary_fungible_store::transfer(
        //     &vault_addr,
        //     fa_coin::get_metadata(),
        //     account_addr,
        //     amount
        // );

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
        assert!(exists<Vault>(vault_addr), EVAULT_NOT_FOUND);

        let vault = borrow_global_mut<Vault>(vault_addr);
        assert!(signer::address_of(account) == vault.manager, ENOT_AUTHORIZED);

        vault.strategy = option::some(strategy);
    }

    // /// Deploy idle assets to strategy
    // public entry fun deploy_to_strategy(
    //     account: &signer,
    //     vault_addr: address,
    //     amount: u64
    // ) acquires Vault {
    //     assert!(amount > 0, EINVALID_AMOUNT);
    //     assert!(exists<Vault>(vault_addr), EVAULT_NOT_FOUND);

    //     let vault = borrow_global_mut<Vault>(vault_addr);
    //     assert!(signer::address_of(account) == vault.manager, ENOT_AUTHORIZED);
    //     assert!(vault.idle_assets >= amount, EINSUFFICIENT_BALANCE);
    //     assert!(option::is_some(&vault.strategy), ENOT_AUTHORIZED);

    //     // Transfer assets from vault to strategy
    //     primary_fungible_store::transfer(
    //         &vault_addr,
    //         fa_coin::get_metadata(),
    //         *option::borrow(&vault.strategy),
    //         amount
    //     );

    //     // Update vault state
    //     vault.idle_assets = vault.idle_assets - amount;
    // }

    // /// Retrieve assets from strategy
    // public entry fun retrieve_from_strategy(
    //     account: &signer,
    //     vault_addr: address,
    //     amount: u64
    // ) acquires Vault {
    //     assert!(amount > 0, EINVALID_AMOUNT);
    //     assert!(exists<Vault>(vault_addr), EVAULT_NOT_FOUND);

    //     let vault = borrow_global_mut<Vault>(vault_addr);
    //     assert!(signer::address_of(account) == vault.manager, ENOT_AUTHORIZED);
    //     assert!(option::is_some(&vault.strategy), ENOT_AUTHORIZED);

    //     let deployed_amount = vault.total_assets - vault.idle_assets;
    //     assert!(deployed_amount >= amount, EINSUFFICIENT_BALANCE);

    //     // Transfer assets from strategy back to vault
    //     primary_fungible_store::transfer(
    //         option::borrow(&vault.strategy),
    //         fa_coin::get_metadata(),
    //         vault_addr,
    //         amount
    //     );

    //     // Update vault state
    //     vault.idle_assets = vault.idle_assets + amount;
    // }

    // // Move Prover Specifications

    // spec schema VaultState {
    //     vault: Vault;

    //     /// Total assets must be greater than or equal to idle assets
    //     invariant vault.total_assets >= vault.idle_assets;

    //     /// All amounts must be non-negative
    //     invariant vault.total_assets >= 0;
    //     invariant vault.idle_assets >= 0;
    // }

    // spec Vault {
    //     include VaultState;
    // }

    // spec create_vault {
    //     let account_addr = signer::address_of(account);

    //     /// Vault must not already exist
    //     aborts_if exists<Vault>(account_addr);

    //     /// Ensures vault is created with correct initial state
    //     ensures exists<Vault>(account_addr);
    //     ensures global<Vault>(account_addr).total_assets == 0;
    //     ensures global<Vault>(account_addr).idle_assets == 0;
    //     ensures global<Vault>(account_addr).manager == account_addr;
    //     ensures option::is_none(global<Vault>(account_addr).strategy);
    // }

    // spec deposit {
    //     let post vault = global<Vault>(vault_addr);
    //     let pre_vault = global<Vault>(vault_addr);

    //     /// Amount must be positive
    //     aborts_if amount <= 0;

    //     /// Vault must exist
    //     aborts_if !exists<Vault>(vault_addr);

    //     /// Ensures vault state is updated correctly
    //     ensures vault.total_assets == pre_vault.total_assets + amount;
    //     ensures vault.idle_assets == pre_vault.idle_assets + amount;
    // }

    // spec withdraw {
    //     let account_addr = signer::address_of(account);
    //     let post vault = global<Vault>(vault_addr);
    //     let pre_vault = global<Vault>(vault_addr);

    //     /// Amount must be positive
    //     aborts_if amount <= 0;

    //     /// Vault must exist
    //     aborts_if !exists<Vault>(vault_addr);

    //     /// Must have sufficient idle assets
    //     aborts_if pre_vault.idle_assets < amount;

    //     /// Only manager can withdraw
    //     aborts_if account_addr != pre_vault.manager;

    //     /// Ensures vault state is updated correctly
    //     ensures vault.total_assets == pre_vault.total_assets - amount;
    //     ensures vault.idle_assets == pre_vault.idle_assets - amount;
    // }

    // spec deploy_to_strategy {
    //     let account_addr = signer::address_of(account);
    //     let post vault = global<Vault>(vault_addr);
    //     let pre_vault = global<Vault>(vault_addr);

    //     /// Basic requirements
    //     aborts_if amount <= 0;
    //     aborts_if !exists<Vault>(vault_addr);

    //     /// Must be manager
    //     aborts_if account_addr != pre_vault.manager;

    //     /// Must have sufficient idle assets
    //     aborts_if pre_vault.idle_assets < amount;

    //     /// Must have strategy set
    //     aborts_if option::is_none(pre_vault.strategy);

    //     /// Ensures only idle_assets are reduced
    //     ensures vault.total_assets == pre_vault.total_assets;
    //     ensures vault.idle_assets == pre_vault.idle_assets - amount;
    // }

    // spec retrieve_from_strategy {
    //     let account_addr = signer::address_of(account);
    //     let post vault = global<Vault>(vault_addr);
    //     let pre_vault = global<Vault>(vault_addr);
    //     let deployed_amount = pre_vault.total_assets - pre_vault.idle_assets;

    //     /// Basic requirements
    //     aborts_if amount <= 0;
    //     aborts_if !exists<Vault>(vault_addr);

    //     /// Must be manager
    //     aborts_if account_addr != pre_vault.manager;

    //     /// Must have strategy set
    //     aborts_if option::is_none(pre_vault.strategy);

    //     /// Must have sufficient assets in strategy
    //     aborts_if deployed_amount < amount;

    //     /// Ensures only idle_assets are increased
    //     ensures vault.total_assets == pre_vault.total_assets;
    //     ensures vault.idle_assets == pre_vault.idle_assets + amount;
    // }
}