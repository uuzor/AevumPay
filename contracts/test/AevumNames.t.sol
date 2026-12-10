// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {AevumNames} from "../src/AevumNames.sol";

contract AevumNamesTest is Test {
    AevumNames names;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    function setUp() public {
        names = new AevumNames();
    }

    // ---------- claiming ----------

    function test_claim_resolvesAndReverseResolves() public {
        vm.prank(alice);
        uint256 id = names.claim("ada");

        assertEq(names.resolve("ada"), alice);
        assertEq(names.reverse(alice), "ada");
        assertEq(names.ownerOf(id), alice);
        assertEq(names.nameOfToken(id), "ada");
        assertEq(id, names.idOf("ada"));
    }

    function test_claim_rejectsDuplicate() public {
        vm.prank(alice);
        names.claim("ada");
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(AevumNames.NameTaken.selector, "ada"));
        names.claim("ada");
    }

    function test_claim_rejectsReserved() public {
        names.reserve("aevum");
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(AevumNames.NameReservedError.selector, "aevum"));
        names.claim("aevum");

        names.unreserve("aevum");
        vm.prank(alice);
        names.claim("aevum");
        assertEq(names.resolve("aevum"), alice);
    }

    function test_release_freesTheName() public {
        vm.startPrank(alice);
        names.claim("ada");
        names.release("ada");
        vm.stopPrank();

        assertEq(names.resolve("ada"), address(0));
        assertEq(names.reverse(alice), "");

        vm.prank(bob);
        names.claim("ada");
        assertEq(names.resolve("ada"), bob);
        assertEq(names.reverse(bob), "ada");
    }

    function test_release_onlyOwner() public {
        vm.prank(alice);
        names.claim("ada");
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(AevumNames.NotNameOwner.selector, "ada", bob));
        names.release("ada");
    }

    // ---------- primary name ----------

    function test_primaryName_canBeChosen() public {
        vm.startPrank(alice);
        names.claim("ada");
        names.claim("ada-pay");
        names.setPrimary("ada-pay");
        vm.stopPrank();
        assertEq(names.reverse(alice), "ada-pay");
        assertEq(names.resolve("ada"), alice, "other names still resolve");
    }

    function test_transfer_movesNameAndClearsOldPrimary() public {
        vm.startPrank(alice);
        names.claim("ada");
        names.transferFrom(alice, bob, names.idOf("ada"));
        vm.stopPrank();

        assertEq(names.resolve("ada"), bob);
        assertEq(names.reverse(alice), "", "old owner no longer points at it");
        assertEq(names.reverse(bob), "ada", "new owner gets it as primary");
    }

    // ---------- validation ----------

    function test_isValidName() public view {
        assertTrue(names.isValidName("ada"));
        assertTrue(names.isValidName("ada-pay"));
        assertTrue(names.isValidName("a1b"));
        assertTrue(names.isValidName("abcdefghij1234567890")); // 20

        assertFalse(names.isValidName("ab"), "too short");
        assertFalse(names.isValidName("abcdefghij12345678901"), "too long");
        assertFalse(names.isValidName("Ada"), "uppercase");
        assertFalse(names.isValidName("ada_pay"), "underscore");
        assertFalse(names.isValidName("ada.pay"), "dot");
        assertFalse(names.isValidName("-ada"), "leading hyphen");
        assertFalse(names.isValidName("ada-"), "trailing hyphen");
        assertFalse(names.isValidName("ada--pay"), "double hyphen");
        assertFalse(names.isValidName("ada pay"), "space");
        assertFalse(names.isValidName(""), "empty");
    }

    function test_resolve_invalidReturnsZero() public view {
        assertEq(names.resolve("A"), address(0));
        assertEq(names.resolve(""), address(0));
    }

    function test_reserve_onlyOwner() public {
        vm.prank(alice);
        vm.expectRevert();
        names.reserve("pay");
    }
}
