// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IPactRegistry} from "./IPactRegistry.sol";

interface IResolver {
    /// @notice Called by registry to check if this resolver can resolve a pact
    function canResolve(bytes32 pactId) external view returns (bool);

    /// @notice Submit a resolution for a pact
    /// @dev Only callable by authorized resolver operators
    function submitResolution(bytes32 pactId, IPactRegistry.Outcome outcome, string calldata reasonHash) external;
}
