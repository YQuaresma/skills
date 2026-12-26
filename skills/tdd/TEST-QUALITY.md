# Writing tests worth trusting

A good test describes what the code does for its caller, so it keeps passing when you rewrite the inside. A bad one fails the moment you restructure, though nothing visible changed.

## Test through the front door

Call the code the way its users do, and check what they would see.

```python
# Good: a user-level story, checked through the public API
def test_expired_coupon_is_rejected():
    cart = Cart()
    cart.add(Item("kettle", cents=4000))
    result = cart.apply_coupon(Coupon("SPRING", expires="2024-03-01"), today="2024-04-01")
    assert result.ok is False
    assert cart.total_cents() == 4000
```

## Four ways a test goes wrong

**1. It asserts on how the work is done.**

```typescript
// Bad: breaks if sendWelcome is renamed or inlined, though users see no change
test("signup calls mailer.send", async () => {
  const mailer = { send: vi.fn() };
  await signup({ email: "a@example.test" }, { mailer });
  expect(mailer.send).toHaveBeenCalledWith("welcome", "a@example.test");
});
```
Check the outcome instead: the fake mailbox at the boundary holds one welcome message for that address.

**2. It checks by going around the interface.**

```typescript
// Bad: reads the table directly
await createUser({ name: "Alice" });
expect(await db.query("select 1 from users where name = 'Alice'")).toHaveLength(1);

// Good: asks the code's own API
const { id } = await createUser({ name: "Alice" });
expect((await getUser(id)).name).toBe("Alice");
```

**3. It can't fail** (a tautology). The expected value is worked out the same way the code works it out, so any bug in the logic is copied into the test.

```python
# Bad
expected = sum(l.qty * l.price for l in lines)
assert invoice_total(lines) == expected

# Good: a worked example you did by hand
assert invoice_total([Line(qty=2, price=300), Line(qty=1, price=150)]) == 750
```
A getter test, a pass-through call, or a check that a mock returns what you told it to would still pass with the behaviour deleted. Delete those tests.

**4. It gives a different answer on a different run.** Real clocks, random values, test order, shared files, and the network all do this. Freeze the clock, seed the random generator, give each test its own temp directory.

## Shell and scripts

For a script, run it in a scratch directory with a fixture and check exit code, stdout and the files it left behind. A `bats` or plain-bash test that runs the real script on a throwaway `$HOME` counts as test-through-the-front-door.

## Helpers

Code that only tests use (reset, cleanup, builders) lives in test utilities, not in production modules.
