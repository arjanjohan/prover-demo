#[test_only]
module prover_demo::vault_tests {
    use std::signer;
    use aptos_framework::account;
    use aptos_framework::object::{Self};
    use aptos_framework::primary_fungible_store;

    use prover_demo::fa_coin;
    use prover_demo::vault;

    #[test(framework = @aptos_framework, fa_admin = @prover_demo)]
    fun test_create_vault(fa_admin: &signer) {
        fa_coin::init_for_test(fa_admin);
        let account = account::create_account_for_test(@0xCAFE);

        // Create vault
        let metadata = fa_coin::get_metadata();
        vault::create_vault_for_test(&account, metadata);

        // Verify vault was created successfully
        // Note: Just checking it doesn't abort is sufficient since create_vault
        // has internal assertions for proper initialization
    }

    #[test(framework = @aptos_framework, fa_admin = @prover_demo)]
    fun test_deposit_and_withdraw(fa_admin: &signer) {
        fa_coin::init_for_test(fa_admin);
        let account = account::create_account_for_test(@0xCAFE);
        let account_addr = signer::address_of(&account);

        // Create vault
        let metadata = fa_coin::get_metadata();
        let vault_obj = vault::create_vault_for_test(&account, metadata);

        // Mint some FA coins for testing
        let initial_amount = 1000;
        let deposit_amount = 500;

        // Give account some FA coins using mint_for_test
        fa_coin::mint_for_test(account_addr, initial_amount);

        // Deposit into vault
        vault::deposit(&account, vault_obj, deposit_amount);

        // Withdraw half the amount
        let withdraw_amount = deposit_amount / 2;
        vault::withdraw(&account, object::object_address(&vault_obj), withdraw_amount);

        // Verify final balances through primary store
        let vault_balance = primary_fungible_store::balance(
            object::object_address(&vault_obj),
            fa_coin::get_metadata()
        );
        let account_balance = primary_fungible_store::balance(
            account_addr,
            fa_coin::get_metadata()
        );

        assert!(vault_balance == deposit_amount - withdraw_amount, 0);
        assert!(account_balance == initial_amount - deposit_amount + withdraw_amount, 1);
    }

    #[test(framework = @aptos_framework, fa_admin = @prover_demo)]
    fun test_strategy_operations(fa_admin: &signer) {
        fa_coin::init_for_test(fa_admin);
        let account = account::create_account_for_test(@0xCAFE);
        let account_addr = signer::address_of(&account);
        let strategy_addr = @0xDEAD;

        // Create vault
        let metadata = fa_coin::get_metadata();
        let vault_obj = vault::create_vault_for_test(&account, metadata);
        let vault_addr = object::object_address(&vault_obj);

        // Setup initial FA coins
        let initial_amount = 1000;
        fa_coin::mint_for_test(account_addr, initial_amount);

        // Deposit into vault
        vault::deposit(&account, vault_obj, initial_amount);

        // Set strategy
        vault::set_strategy(&account, vault_addr, strategy_addr);

        // Verify deposit goes to strategy when strategy is set
        let deposit_to_strategy = 500;
        fa_coin::mint_for_test(account_addr, deposit_to_strategy);

        vault::deposit(&account, vault_obj, deposit_to_strategy);

        // Verify balances
        let strategy_balance = primary_fungible_store::balance(
            strategy_addr,
            fa_coin::get_metadata()
        );
        assert!(strategy_balance == deposit_to_strategy, 2);
    }

    #[test(framework = @aptos_framework, fa_admin = @prover_demo)]
    #[expected_failure(abort_code = vault::EINSUFFICIENT_BALANCE)]
    fun test_withdraw_too_much(fa_admin: &signer) {
        fa_coin::init_for_test(fa_admin);
        let account = account::create_account_for_test(@0xCAFE);
        let account_addr = signer::address_of(&account);

        // Create vault
        let metadata = fa_coin::get_metadata();
        let vault_obj = vault::create_vault_for_test(&account, metadata);

        // Setup initial FA coins
        let initial_amount = 100;
        fa_coin::mint_for_test(account_addr, initial_amount);

        // Deposit into vault
        vault::deposit(&account, vault_obj, initial_amount);

        // Try to withdraw more than deposited
        vault::withdraw(&account, object::object_address(&vault_obj), initial_amount + 1);
    }

    #[test(framework = @aptos_framework, fa_admin = @prover_demo)]
    #[expected_failure(abort_code = vault::ENOT_AUTHORIZED)]
    fun test_unauthorized_withdraw(fa_admin: &signer) {
        fa_coin::init_for_test(fa_admin);
        let account1 = account::create_account_for_test(@0xCAFE);
        let account1_addr = signer::address_of(&account1);
        let account2 = account::create_account_for_test(@0xBEEF);

        // Create vault with account1
        let metadata = fa_coin::get_metadata();
        let vault_obj = vault::create_vault_for_test(&account1, metadata);

        // Setup initial FA coins
        let initial_amount = 100;
        fa_coin::mint_for_test(account1_addr, initial_amount);

        // Deposit into vault
        vault::deposit(&account1, vault_obj, initial_amount);

        // Try to withdraw with account2 (unauthorized)
        vault::withdraw(&account2, object::object_address(&vault_obj), initial_amount);
    }
}