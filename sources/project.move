module MyModule::TestTokenFaucet {
    use aptos_framework::signer;
    use aptos_framework::coin;
    use aptos_framework::aptos_coin::AptosCoin;
    use aptos_framework::timestamp;

    /// Error codes
    const E_FAUCET_NOT_INITIALIZED: u64 = 1;
    const E_INSUFFICIENT_FAUCET_BALANCE: u64 = 2;
    const E_CLAIM_TOO_FREQUENT: u64 = 3;
    const E_EXCEEDS_MAX_CLAIM_AMOUNT: u64 = 4;

    /// Struct representing the faucet configuration and state
    struct Faucet has store, key {
        total_distributed: u64,     // Total tokens distributed so far
        max_claim_amount: u64,      // Maximum tokens a user can claim at once
        claim_cooldown: u64,        // Cooldown period in seconds between claims
        last_claim_time: u64,       // Timestamp of the last claim (simple implementation)
    }

    /// Function to initialize the faucet with configuration parameters
    public fun initialize_faucet(
        owner: &signer, 
        max_claim_amount: u64, 
        claim_cooldown: u64
    ) {
        let faucet = Faucet {
            total_distributed: 0,
            max_claim_amount,
            claim_cooldown,
            last_claim_time: 0,
        };
        move_to(owner, faucet);
    }

    /// Function for users to claim test tokens from the faucet
    public fun claim_tokens(
        faucet_owner: &signer,
        claimer_address: address, 
        amount: u64
    ) acquires Faucet {
        let owner_addr = signer::address_of(faucet_owner);
        
        // Check if faucet exists
        assert!(exists<Faucet>(owner_addr), E_FAUCET_NOT_INITIALIZED);
        
        let faucet = borrow_global_mut<Faucet>(owner_addr);
        let current_time = timestamp::now_seconds();
        
        // Check claim amount limit
        assert!(amount <= faucet.max_claim_amount, E_EXCEEDS_MAX_CLAIM_AMOUNT);
        
        // Check cooldown period (simplified - using global cooldown)
        assert!(
            current_time >= faucet.last_claim_time + faucet.claim_cooldown, 
            E_CLAIM_TOO_FREQUENT
        );
        
        // Check if faucet has sufficient balance
        let faucet_balance = coin::balance<AptosCoin>(owner_addr);
        assert!(faucet_balance >= amount, E_INSUFFICIENT_FAUCET_BALANCE);
        
        // Transfer tokens from faucet owner to claimer
        let tokens = coin::withdraw<AptosCoin>(faucet_owner, amount);
        coin::deposit<AptosCoin>(claimer_address, tokens);
        
        // Update faucet state
        faucet.total_distributed = faucet.total_distributed + amount;
        faucet.last_claim_time = current_time;
    }
}