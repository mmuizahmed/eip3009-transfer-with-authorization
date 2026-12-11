// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/AuthToken.sol";

contract AuthTokenTest is Test {
    AuthToken token;
    uint256 holderKey = 0xA11CE;
    address holder;
    address recipient = makeAddr("recipient");
    address relayer = makeAddr("relayer");

    function setUp() public {
        token = new AuthToken();
        holder = vm.addr(holderKey);
        token.mint(holder, 1000 ether);
    }

    function signAuth(address to, uint256 value, uint256 validAfter, uint256 validBefore, bytes32 nonce)
        internal
        view
        returns (uint8 v, bytes32 r, bytes32 s)
    {
        bytes32 digest = token.getDigest(holder, to, value, validAfter, validBefore, nonce);
        return vm.sign(holderKey, digest);
    }

    function testRelayerSubmitsAuthorization() public {
        bytes32 nonce = keccak256("nonce-1");
        (uint8 v, bytes32 r, bytes32 s) =
            signAuth(recipient, 100 ether, 0, block.timestamp + 1 hours, nonce);
        vm.prank(relayer);
        token.transferWithAuthorization(
            holder, recipient, 100 ether, 0, block.timestamp + 1 hours, nonce, v, r, s
        );
        assertEq(token.balanceOf(recipient), 100 ether);
        assertEq(token.balanceOf(holder), 900 ether);
        assertTrue(token.authorizationState(holder, nonce));
    }

    function testReplayFails() public {
        bytes32 nonce = keccak256("nonce-2");
        (uint8 v, bytes32 r, bytes32 s) =
            signAuth(recipient, 50 ether, 0, block.timestamp + 1 hours, nonce);
        token.transferWithAuthorization(
            holder, recipient, 50 ether, 0, block.timestamp + 1 hours, nonce, v, r, s
        );
        vm.expectRevert("nonce already used");
        token.transferWithAuthorization(
            holder, recipient, 50 ether, 0, block.timestamp + 1 hours, nonce, v, r, s
        );
    }

    function testExpiredAuthorizationFails() public {
        bytes32 nonce = keccak256("nonce-3");
        uint256 validBefore = block.timestamp + 10;
        (uint8 v, bytes32 r, bytes32 s) = signAuth(recipient, 10 ether, 0, validBefore, nonce);
        vm.warp(validBefore + 1);
        vm.expectRevert("authorization expired");
        token.transferWithAuthorization(holder, recipient, 10 ether, 0, validBefore, nonce, v, r, s);
    }

    function testNotYetValidFails() public {
        bytes32 nonce = keccak256("nonce-4");
        uint256 validAfter = block.timestamp + 1 hours;
        (uint8 v, bytes32 r, bytes32 s) =
            signAuth(recipient, 10 ether, validAfter, validAfter + 1 hours, nonce);
        vm.expectRevert("not valid yet");
        token.transferWithAuthorization(
            holder, recipient, 10 ether, validAfter, validAfter + 1 hours, nonce, v, r, s
        );
    }
}
