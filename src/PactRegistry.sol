// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IPactRegistry} from "./interfaces/IPactRegistry.sol";

contract PactRegistry is IPactRegistry {
    struct Pact {
        address client;
        address provider;
        bytes32 termsHash;
        address resolver;
        uint256 stakeAmount;
        PactState state;
        bool clientSigned;
        bool providerSigned;
        Resolution resolution;
    }

    mapping(bytes32 => Pact) public pacts;

    uint256 private _nonce;

    modifier onlyParty(bytes32 pactId) {
        _onlyParty(pactId);
        _;
    }

    modifier onlyResolver(bytes32 pactId) {
        _onlyResolver(pactId);
        _;
    }

    modifier inState(bytes32 pactId, PactState expected) {
        _inState(pactId, expected);
        _;
    }

    function _onlyParty(bytes32 pactId) internal view {
        require(msg.sender == pacts[pactId].client || msg.sender == pacts[pactId].provider, "Not a party");
    }

    function _onlyResolver(bytes32 pactId) internal view {
        require(msg.sender == pacts[pactId].resolver, "Not resolver");
    }

    function _inState(bytes32 pactId, PactState expected) internal view {
        require(pacts[pactId].state == expected, "Invalid state");
    }

    function createPact(address provider, bytes32 termsHash, address resolver, uint256 stakeAmount)
        external
        returns (bytes32 pactId)
    {
        // Generate unique pact ID
        pactId = keccak256(abi.encodePacked(msg.sender, provider, termsHash, block.timestamp, _nonce++));

        pacts[pactId] = Pact({
            client: msg.sender,
            provider: provider,
            termsHash: termsHash,
            resolver: resolver,
            stakeAmount: stakeAmount,
            state: PactState.Proposed,
            clientSigned: false,
            providerSigned: false,
            resolution: Resolution({outcome: Outcome.None, reasonHash: "", resolvedAt: 0})
        });

        emit PactCreated(pactId, msg.sender, provider, resolver);
    }

    function signPact(bytes32 pactId) external onlyParty(pactId) inState(pactId, PactState.Proposed) {
        Pact storage pact = pacts[pactId];

        if (msg.sender == pact.client) {
            require(!pact.clientSigned, "Already signed");
            pact.clientSigned = true;
        } else {
            require(!pact.providerSigned, "Already signed");
            pact.providerSigned = true;
        }

        emit PactSigned(pactId, msg.sender);

        // If both signed, activate
        if (pact.clientSigned && pact.providerSigned) {
            pact.state = PactState.Active;
            emit PactActive(pactId);
        }
    }

    function disputePact(bytes32 pactId) external onlyParty(pactId) inState(pactId, PactState.Active) {
        pacts[pactId].state = PactState.Disputed;
        emit PactDisputed(pactId, msg.sender);
    }

    function resolvePact(bytes32 pactId, Outcome outcome, string calldata reasonHash) external onlyResolver(pactId) {
        Pact storage pact = pacts[pactId];
        require(pact.state == PactState.Active || pact.state == PactState.Disputed, "Cannot resolve");

        pact.state = PactState.Resolved;
        pact.resolution = Resolution({outcome: outcome, reasonHash: reasonHash, resolvedAt: block.timestamp});

        emit PactResolved(pactId, outcome);
    }

    function getPact(bytes32 pactId)
        external
        view
        returns (
            address client,
            address provider,
            bytes32 termsHash,
            address resolver,
            uint256 stakeAmount,
            PactState state,
            bool clientSigned,
            bool providerSigned
        )
    {
        Pact storage pact = pacts[pactId];
        return (
            pact.client,
            pact.provider,
            pact.termsHash,
            pact.resolver,
            pact.stakeAmount,
            pact.state,
            pact.clientSigned,
            pact.providerSigned
        );
    }

    function getResolution(bytes32 pactId) external view returns (Resolution memory) {
        return pacts[pactId].resolution;
    }
}
