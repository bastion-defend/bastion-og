// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";
import { IBastionPolicy } from "./interfaces/IBastionPolicy.sol";

contract BastionPolicy is IBastionPolicy, Ownable {
    mapping(address agent => mapping(address target => mapping(bytes4 selector => bool))) private
        _allowlist;
    mapping(address agent => Policy) private _policies;
    mapping(address agent => uint count) private _txCount;
    mapping(address agent => uint windowStart) private _txWindow;
    mapping(address agent => uint timestamp) private _lastTx;

    uint private constant _WINDOW_DURATION = 1 days;

    constructor(
        address _owner
    ) Ownable(_owner) { }

    function setPolicy(
        address agent,
        Policy calldata policy
    ) external override onlyOwner {
        if (policy.agent == address(0)) revert AgentNotRegistered(address(0));
        Policy storage old = _policies[agent];
        for (uint i = 0; i < old.allowedTargets.length; i++) {
            for (uint j = 0; j < old.allowedSelectors.length; j++) {
                _allowlist[agent][old.allowedTargets[i]][old.allowedSelectors[j]] = false;
            }
        }
        _policies[agent] = policy;
        for (uint i = 0; i < policy.allowedTargets.length; i++) {
            for (uint j = 0; j < policy.allowedSelectors.length; j++) {
                _allowlist[agent][policy.allowedTargets[i]][policy.allowedSelectors[j]] = true;
            }
        }
        _txCount[agent] = 0;
        _txWindow[agent] = block.timestamp;
    }

    function removePolicy(
        address agent
    ) external override onlyOwner {
        Policy storage p = _policies[agent];
        for (uint i = 0; i < p.allowedTargets.length; i++) {
            for (uint j = 0; j < p.allowedSelectors.length; j++) {
                _allowlist[agent][p.allowedTargets[i]][p.allowedSelectors[j]] = false;
            }
        }
        delete _policies[agent];
        delete _txCount[agent];
        delete _txWindow[agent];
        delete _lastTx[agent];
    }

    function checkTransaction(
        address agent,
        address target,
        uint value,
        bytes calldata callData
    ) external view override returns (bool allowed, bytes memory reason) {
        Policy storage policy = _policies[agent];
        if (policy.agent == address(0)) return (false, abi.encodePacked("PolicyNotSet"));
        if (!policy.isActive) return (false, abi.encodePacked("PolicyInactive"));

        bytes4 selector;
        if (callData.length >= 4) {
            assembly {
                selector := calldataload(callData.offset)
            }
        }
        if (!_allowlist[agent][target][selector]) {
            return (false, abi.encodePacked("TargetNotAllowed"));
        }
        if (value > policy.maxValuePerTx) return (false, abi.encodePacked("ValueExceedsLimit"));
        if (_txCount[agent] >= policy.dailyTxLimit) {
            return (false, abi.encodePacked("DailyTxLimitExceeded"));
        }
        if (block.timestamp < _lastTx[agent] + policy.cooldownSeconds) {
            return (false, abi.encodePacked("CooldownNotElapsed"));
        }
        return (true, "");
    }

    function getPolicy(
        address agent
    ) external view override returns (Policy memory) {
        if (_policies[agent].agent == address(0)) revert AgentNotRegistered(agent);
        return _policies[agent];
    }

    function getTxCount(
        address agent
    ) external view override returns (uint) {
        if (block.timestamp >= _txWindow[agent] + _WINDOW_DURATION) return 0;
        return _txCount[agent];
    }

    function isSelectorAllowed(
        address agent,
        address target,
        bytes4 selector
    ) external view returns (bool) {
        return _allowlist[agent][target][selector];
    }
}
