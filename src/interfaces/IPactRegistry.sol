// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IPactRegistry {
    enum PactState {
        Proposed,
        Active,
        Disputed,
        Resolved
    }
    enum Outcome {
        None,
        Fulfilled,
        Breached,
        Partial
    }
    enum Role {
        Client,
        Provider
    }

    struct Party {
        address addr;
        Role role;
        bool signed;
    }

    struct Resolution {
        Outcome outcome;
        string reasonHash; // IPFS hash of detailed reasoning
        uint256 resolvedAt;
    }

    event PactCreated(bytes32 indexed pactId, address indexed client, address indexed provider, address resolver);
    event PactSigned(bytes32 indexed pactId, address indexed party);
    event PactActive(bytes32 indexed pactId);
    event PactDisputed(bytes32 indexed pactId, address indexed disputedBy);
    event PactResolved(bytes32 indexed pactId, Outcome outcome);

    function createPact(address provider, bytes32 termsHash, address resolver, uint256 stakeAmount)
        external
        returns (bytes32 pactId);

    function signPact(bytes32 pactId) external;

    function disputePact(bytes32 pactId) external;

    function resolvePact(bytes32 pactId, Outcome outcome, string calldata reasonHash) external;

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
        );

    function getResolution(bytes32 pactId) external view returns (Resolution memory);
}
