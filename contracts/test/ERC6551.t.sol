// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {AevumNames} from "../src/AevumNames.sol";
import {ERC6551Account} from "../src/ERC6551Account.sol";
import {ERC6551Registry} from "../src/ERC6551Registry.sol";
import {MockUSD8} from "../src/mocks/MockUSD8.sol";

contract ERC6551Test is Test {
    AevumNames names;
    ERC6551Registry registry;
    MockUSD8 token;

    uint256 ownerPk = 0xA11CE;
    address owner;
    address other = makeAddr("other");
    address worker = makeAddr("worker");

    uint256 tokenId;
    address account;

    function setUp() public {
        owner = vm.addr(ownerPk);
        token = new MockUSD8();
        names = new AevumNames();
        registry = new ERC6551Registry();

        vm.prank(owner);
        tokenId = names.claim("ada");
        account = registry.createAccount(address(names), tokenId, 0, address(0));

        token.mint(owner, 1_000e6);
        vm.prank(owner);
        token.transfer(account, 100e6);
    }

    function test_deterministicAddress() public view {
        assertEq(registry.accountOf(address(names), tokenId, 0, address(0), block.chainid), account);
        assertEq(tokenId, names.idOf("ada"));
    }

    function test_createIsIdempotent() public {
        assertEq(registry.createAccount(address(names), tokenId, 0, address(0)), account);
    }

    function test_tokenBinding() public view {
        (uint256 chainId, address tokenContract, uint256 id) = ERC6551Account(payable(account)).token();
        assertEq(chainId, block.chainid);
        assertEq(tokenContract, address(names));
        assertEq(id, tokenId);
        assertEq(ERC6551Account(payable(account)).owner(), owner);
    }

    function test_ownerExecutesTransfer() public {
        bytes memory data = abi.encodeCall(IERC20.transfer, (worker, 40e6));
        vm.prank(owner);
        ERC6551Account(payable(account)).execute(address(token), 0, data, 0);
        assertEq(token.balanceOf(worker), 40e6);
        assertEq(token.balanceOf(account), 60e6);
    }

    function test_nonOwnerCannotExecute() public {
        vm.prank(other);
        vm.expectRevert(
            abi.encodeWithSelector(ERC6551Account.NotOwner.selector, other, owner)
        );
        ERC6551Account(payable(account)).execute(address(token), 0, abi.encodeCall(IERC20.transfer, (other, 1e6)), 0);
    }

    function test_controlFollowsNftTransfer() public {
        vm.prank(owner);
        names.transferFrom(owner, other, tokenId);

        assertEq(ERC6551Account(payable(account)).owner(), other);

        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(ERC6551Account.NotOwner.selector, owner, other));
        ERC6551Account(payable(account)).execute(address(token), 0, abi.encodeCall(IERC20.transfer, (owner, 1e6)), 0);

        vm.prank(other);
        ERC6551Account(payable(account)).execute(address(token), 0, abi.encodeCall(IERC20.transfer, (worker, 10e6)), 0);
        assertEq(token.balanceOf(worker), 10e6);
    }

    function test_isValidSignatureByOwner() public view {
        bytes32 hash = keccak256("hello");
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPk, hash);
        bytes memory sig = abi.encodePacked(r, s, bytes1(v));
        assertEq(ERC6551Account(payable(account)).isValidSignature(hash, sig), bytes4(0x1626ba7e));
    }

    function test_isValidSignatureRejectsStranger() public view {
        bytes32 hash = keccak256("hello");
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(0xB0B, hash);
        bytes memory sig = abi.encodePacked(r, s, bytes1(v));
        assertEq(ERC6551Account(payable(account)).isValidSignature(hash, sig), bytes4(0xffffffff));
    }

    function test_nonzeroImplementationRejected() public {
        vm.expectRevert(abi.encodeWithSelector(ERC6551Registry.UnsupportedImplementation.selector, address(1)));
        registry.createAccount(address(names), tokenId, 1, address(1));
    }
}
