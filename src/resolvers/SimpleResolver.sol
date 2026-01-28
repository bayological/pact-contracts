// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IResolver} from "../interfaces/IResolver.sol";
import {IPactRegistry} from "../interfaces/IPactRegistry.sol";

/// @title SimpleResolver
/// @notice A basic resolver where an owner can submit resolutions
/// @dev This is a reference implementationm, production resolvers would have more complex logic
contract SimpleResolver is IResolver {
    address public owner;
    IPactRegistry public registry;

    constructor(address _registry) {
        owner = msg.sender;
        registry = IPactRegistry(_registry);
    }

    function canResolve(bytes32 pactId) external view returns (bool) {
        // This resolver can resolve any pact it's assigned to
        (, , , address resolver, , , , ) = registry.getPact(pactId);
        return resolver == address(this);
    }

    function submitResolution(
        bytes32 pactId,
        IPactRegistry.Outcome outcome,
        string calldata reasonHash
    ) external {
        require(msg.sender == owner, "Not owner");
        registry.resolvePact(pactId, outcome, reasonHash);
    }
}
