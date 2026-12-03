const assert = require("node:assert/strict");
const test = require("node:test");

const {resolveConnectionRoles} = require("../connection");

test("a parent can request a connection with a child", () => {
  assert.deepEqual(
      resolveConnectionRoles(
          "parent-1",
          {isParent: true},
          "child-1",
          {isParent: false},
      ),
      {parentId: "parent-1", childId: "child-1"},
  );
});

test("a child can request a connection with a parent", () => {
  assert.deepEqual(
      resolveConnectionRoles(
          "child-1",
          {isParent: false},
          "parent-1",
          {isParent: true},
      ),
      {parentId: "parent-1", childId: "child-1"},
  );
});

test("accounts with the same role cannot request a connection", () => {
  assert.throws(
      () => resolveConnectionRoles(
          "child-1",
          {isParent: false},
          "child-2",
          {isParent: false},
      ),
      (error) => error.code === "failed-precondition",
  );
});

test("an account cannot request a connection with itself", () => {
  assert.throws(
      () => resolveConnectionRoles(
          "account-1",
          {isParent: false},
          "account-1",
          {isParent: true},
      ),
      (error) => error.code === "failed-precondition",
  );
});
