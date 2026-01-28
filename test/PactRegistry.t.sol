// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {IPactRegistry} from "../src/interfaces/IPactRegistry.sol";
import {PactRegistry} from "../src/PactRegistry.sol";
import {SimpleResolver} from "../src/resolvers/SimpleResolver.sol";

contract PactRegistryTest is Test {
    PactRegistry public registry;
    SimpleResolver public resolver;

    address client = address(0x1);
    address provider = address(0x2);
    bytes32 termsHash = keccak256("test terms");
    uint256 stakeAmount = 100 ether;

    function setUp() public {
        registry = new PactRegistry();
        resolver = new SimpleResolver(address(registry));
    }

    // Test: Create pact
    function test_CreatePact() public {
        vm.prank(client);
        bytes32 pactId = registry.createPact(provider, termsHash, address(resolver), stakeAmount);

        (
            address _client,
            address _provider,
            bytes32 _termsHash,
            address _resolver,
            uint256 _stakeAmount,
            IPactRegistry.PactState state,
            bool clientSigned,
            bool providerSigned
        ) = registry.getPact(pactId);

        assertEq(_client, client);
        assertEq(_provider, provider);
        assertEq(_termsHash, termsHash);
        assertEq(_resolver, address(resolver));
        assertEq(_stakeAmount, stakeAmount);
        assertEq(uint256(state), uint256(IPactRegistry.PactState.Proposed));
        assertFalse(clientSigned);
        assertFalse(providerSigned);
    }

    // Test: Sign pact (client)
    function test_SignPact_Client() public {
        vm.prank(client);
        bytes32 pactId = registry.createPact(provider, termsHash, address(resolver), stakeAmount);

        vm.prank(client);
        registry.signPact(pactId);

        (,,,,,, bool clientSigned,) = registry.getPact(pactId);
        assertTrue(clientSigned);
    }

    // Test: Sign pact (both) → Active
    function test_SignPact_BothPartiesActivates() public {
        vm.prank(client);
        bytes32 pactId = registry.createPact(provider, termsHash, address(resolver), stakeAmount);

        vm.prank(client);
        registry.signPact(pactId);

        vm.prank(provider);
        registry.signPact(pactId);

        (,,,,, IPactRegistry.PactState state,,) = registry.getPact(pactId);
        assertEq(uint256(state), uint256(IPactRegistry.PactState.Active));
    }

    // Test: Non-party cannot sign
    function test_SignPact_RevertIfNotParty() public {
        vm.prank(client);
        bytes32 pactId = registry.createPact(provider, termsHash, address(resolver), stakeAmount);

        vm.prank(address(0x999));
        vm.expectRevert("Not a party");
        registry.signPact(pactId);
    }

    // Test: Dispute pact
    function test_DisputePact() public {
        bytes32 pactId = _createAndActivatePact();

        vm.prank(client);
        registry.disputePact(pactId);

        (,,,,, IPactRegistry.PactState state,,) = registry.getPact(pactId);
        assertEq(uint256(state), uint256(IPactRegistry.PactState.Disputed));
    }

    // Test: Cannot dispute if not active
    function test_DisputePact_RevertIfNotActive() public {
        vm.prank(client);
        bytes32 pactId = registry.createPact(provider, termsHash, address(resolver), stakeAmount);

        vm.prank(client);
        vm.expectRevert("Invalid state");
        registry.disputePact(pactId);
    }

    // Test: Resolve pact (fulfilled)
    function test_ResolvePact_Fulfilled() public {
        bytes32 pactId = _createAndActivatePact();

        resolver.submitResolution(pactId, IPactRegistry.Outcome.Fulfilled, "ipfs://reasoning");

        (,,,,, IPactRegistry.PactState state,,) = registry.getPact(pactId);
        assertEq(uint256(state), uint256(IPactRegistry.PactState.Resolved));

        IPactRegistry.Resolution memory res = registry.getResolution(pactId);
        assertEq(uint256(res.outcome), uint256(IPactRegistry.Outcome.Fulfilled));
    }

    // Test: Resolve pact (breached)
    function test_ResolvePact_Breached() public {
        bytes32 pactId = _createAndActivatePact();

        resolver.submitResolution(pactId, IPactRegistry.Outcome.Breached, "ipfs://reasoning");

        IPactRegistry.Resolution memory res = registry.getResolution(pactId);
        assertEq(uint256(res.outcome), uint256(IPactRegistry.Outcome.Breached));
    }

    // Test: Resolve disputed pact
    function test_ResolvePact_AfterDispute() public {
        bytes32 pactId = _createAndActivatePact();

        vm.prank(provider);
        registry.disputePact(pactId);

        resolver.submitResolution(pactId, IPactRegistry.Outcome.Partial, "ipfs://reasoning");

        (,,,,, IPactRegistry.PactState state,,) = registry.getPact(pactId);
        assertEq(uint256(state), uint256(IPactRegistry.PactState.Resolved));
    }

    // Test: Only resolver can resolve
    function test_ResolvePact_RevertIfNotResolver() public {
        bytes32 pactId = _createAndActivatePact();

        vm.prank(client);
        vm.expectRevert("Not resolver");
        registry.resolvePact(pactId, IPactRegistry.Outcome.Fulfilled, "");
    }

    // Test: Cannot resolve proposed pact
    function test_ResolvePact_RevertIfProposed() public {
        vm.prank(client);
        bytes32 pactId = registry.createPact(provider, termsHash, address(resolver), stakeAmount);

        vm.expectRevert("Cannot resolve");
        resolver.submitResolution(pactId, IPactRegistry.Outcome.Fulfilled, "");
    }

    // Helper: Create and activate a pact
    function _createAndActivatePact() internal returns (bytes32 pactId) {
        vm.prank(client);
        pactId = registry.createPact(provider, termsHash, address(resolver), stakeAmount);

        vm.prank(client);
        registry.signPact(pactId);

        vm.prank(provider);
        registry.signPact(pactId);
    }
}
