# Fakes and mocks

Replace a dependency only when the real one is out of your control, slow, or unsafe to run. Everything you wrote yourself in the same program stays real.

## What may be replaced

| Dependency | Replace with |
| --- | --- |
| Third-party API (payments, email, SMS) | A fake that implements the same functions and records what it receives |
| A service your team runs, over the network | An in-memory version behind the same interface; the `code-design` skill explains placing that adapter at a seam |
| Clock and randomness | An injected clock; a seeded generator |
| Database | A real test database, reset between tests. Fake it only when you can't get one |
| File system | A real temp directory per test. Fake it only when you can't get one |

Your own classes, modules, and helpers stay real. A test that stubs them proves only that the stub is wired in.

## Making a fake behave

- Assert on the outcome in the real component, not on the call into the fake.
- Before you stub a method, read what else it does (writes, events, cache fill). Keep real whatever the test relies on.
- Build fake responses with the full real shape, not only the fields this test reads. A response missing a field hides bugs that appear in production.

## One function per operation

When code talks to an outside system, give each operation its own function. A single generic `request(path, options)` forces every fake to branch on the path.

```typescript
// Easy to fake: each function returns one shape
const billing = {
  getCustomer: (id: string) => get(`/customers/${id}`),
  listInvoices: (customerId: string) => get(`/customers/${customerId}/invoices`),
  createInvoice: (body: NewInvoice) => post("/invoices", body),
};

// Hard to fake: the fake must inspect `path` and guess
const billing = { request: (path: string, init?: RequestInit) => fetch(path, init) };
```

A test can then fake just `listInvoices`, and you can see at a glance which calls it relies on.
