# Design Patterns & Principles Reference

A teach-by-example guide for Mr. Mentor. Every principle includes a **bad**
example (what Mr. Mentor flags) and a **good** example (what the fix looks like),
so developers understand the *why*, not just the *what*.

---

## SOLID Principles

### 1. Single Responsibility Principle (SRP)

> A class should have one — and only one — reason to change.

**❌ BAD — God class with multiple responsibilities:**
```python
class UserManager:
    def authenticate(self, email, password): ...
    def send_welcome_email(self, user): ...
    def calculate_subscription_price(self, user): ...
    def generate_invoice_pdf(self, user): ...
    def update_profile_picture(self, user, image): ...
    def export_to_csv(self, users): ...
```
*Why it's bad*: A bug in email sending requires changing the same class that
handles authentication. Every developer working on any user feature edits the
same file. Merge conflicts are constant.

**✅ GOOD — Each responsibility in its own class:**
```python
class Authenticator:
    def authenticate(self, email, password): ...

class UserNotifier:
    def send_welcome_email(self, user): ...

class BillingService:
    def calculate_subscription_price(self, user): ...

class InvoiceGenerator:
    def generate_pdf(self, user): ...
```
*Why it's better*: Each class changes for one reason. Email logic changes?
Only `UserNotifier` is touched. Auth changes? Only `Authenticator`. No cascading
edits.

---

### 2. Open/Closed Principle (OCP)

> Open for extension, closed for modification.

**❌ BAD — Adding a new type requires editing existing code:**
```python
def calculate_shipping(order):
    if order.method == "standard":
        return order.weight * 5.0
    elif order.method == "express":
        return order.weight * 12.0
    elif order.method == "overnight":
        return order.weight * 25.0
    # Every new method = edit this function
```

**✅ GOOD — New types extend without modifying existing code:**
```python
class ShippingMethod:
    def calculate(self, order): ...

class StandardShipping(ShippingMethod):
    def calculate(self, order):
        return order.weight * 5.0

class ExpressShipping(ShippingMethod):
    def calculate(self, order):
        return order.weight * 12.0

# Adding overnight = add a new class, touch zero existing code
```

---

### 3. Liskov Substitution Principle (LSP)

> If S is a subtype of T, objects of type T can be replaced with objects of
> type S without breaking the program.

**❌ BAD — Subclass breaks the parent's contract:**
```python
class Bird:
    def fly(self) -> float:
        return self.altitude

class Penguin(Bird):
    def fly(self) -> float:
        raise NotImplementedError("Penguins can't fly")
```
*Why it's bad*: Code that accepts `Bird` and calls `fly()` will crash on
`Penguin`. The subclass violates the parent's promise.

**✅ GOOD — Restructure the hierarchy to respect contracts:**
```python
class Bird:
    def move(self) -> str: ...

class FlyingBird(Bird):
    def move(self) -> str:
        return "flying"

class Penguin(Bird):
    def move(self) -> str:
        return "swimming"
```

---

### 4. Interface Segregation Principle (ISP)

> No client should be forced to depend on methods it doesn't use.

**❌ BAD — Fat interface forces unnecessary implementations:**
```python
class DataStore:
    def read(self, key): ...
    def write(self, key, value): ...
    def delete(self, key): ...
    def list_keys(self): ...
    def watch_changes(self, callback): ...
    def export_to_csv(self): ...
    def import_from_csv(self, path): ...
```
*Why it's bad*: A read-only cache implementation must stub out write, delete,
watch, export, and import — 5 methods it will never use.

**✅ GOOD — Focused interfaces that clients actually need:**
```python
class Readable:
    def read(self, key): ...

class Writable:
    def write(self, key, value): ...
    def delete(self, key): ...

class Exportable:
    def export_to_csv(self): ...

class ReadWriteStore(Readable, Writable):
    ...

class ReadOnlyCache(Readable):
    ...  # Only implements what it needs
```

---

### 5. Dependency Inversion Principle (DIP)

> High-level modules should not depend on low-level modules. Both should depend
> on abstractions.

**❌ BAD — Business logic depends on infrastructure:**
```python
# domain/order_service.py
from adapters.postgres import PostgresDB
from adapters.stripe import StripeClient

class OrderService:
    def __init__(self):
        self.db = PostgresDB()          # hardcoded dependency
        self.payment = StripeClient()   # hardcoded dependency

    def place_order(self, order):
        self.db.save(order)
        self.payment.charge(order.total)
```
*Why it's bad*: Can't test without a real database and Stripe account. Can't
switch to MySQL or a different payment provider without rewriting the service.

**✅ GOOD — Dependencies injected, business logic decoupled:**
```python
# domain/order_service.py
class OrderService:
    def __init__(self, db: DataStore, payment: PaymentGateway):
        self.db = db
        self.payment = payment

    def place_order(self, order):
        self.db.save(order)
        self.payment.charge(order.total)

# Tests use fakes, production uses real implementations
service = OrderService(db=PostgresDB(), payment=StripeClient())
test_service = OrderService(db=FakeDB(), payment=FakePayment())
```

---

## DRY — Don't Repeat Yourself

> Every piece of *knowledge* should have a single authoritative representation.

**❌ BAD — Same validation in two places:**
```python
# api/views.py
def create_user(request):
    if len(request.data["name"]) > 100:
        raise ValidationError("Name too long")

# services/import_users.py
def import_user(row):
    if len(row["name"]) > 255:  # Already disagrees!
        raise ValueError("Name too long")
```

**✅ GOOD — Single source of truth:**
```python
# domain/user.py
MAX_NAME_LENGTH = 100

def validate_name(name: str) -> str:
    if len(name) > MAX_NAME_LENGTH:
        raise ValueError(f"Name exceeds {MAX_NAME_LENGTH} characters")
    return name

# Both callers use the same function
```

**⚠️ Warning**: DRY is about *knowledge*, not *code*. Two functions that look
identical but represent different business concepts (e.g., `validate_email` for
users vs `validate_email` for newsletters with different rules) should NOT be
merged. Merging them creates coupling between unrelated domains.

---

## Naming

### Functions should describe what they do, honestly

**❌ BAD:**
```python
def process(data):       # What process? What data?
def handle(request):     # Handle how?
def do_stuff(items):     # No comment needed
def run():               # Run what?
```

**✅ GOOD:**
```python
def validate_and_save_order(order: Order) -> SavedOrder:
def send_password_reset_email(user: User) -> None:
def calculate_monthly_revenue(invoices: list[Invoice]) -> Decimal:
def retry_failed_webhook_deliveries(since: datetime) -> int:
```

### Booleans should read as yes/no questions

**❌ BAD:**
```python
user.status          # Is this a bool? A string? An enum?
order.flag           # What flag?
config.mode          # What does True mean?
```

**✅ GOOD:**
```python
user.is_active
order.has_shipped
config.is_debug_mode
```

### Avoid encoding type in the name

**❌ BAD:**
```python
user_list = get_users()
name_string = user.name
count_int = len(items)
```

**✅ GOOD:**
```python
users = get_users()
name = user.name
count = len(items)
```

---

## Error Handling

### Errors should be specific, contextual, and actionable

**❌ BAD:**
```python
try:
    result = process_order(order)
except Exception:
    pass  # Silently swallowed — nobody will ever know
```

**❌ ALSO BAD:**
```python
try:
    result = process_order(order)
except Exception:
    raise ValueError("Something went wrong")  # Context lost
```

**✅ GOOD:**
```python
try:
    result = process_order(order)
except PaymentDeclinedError as e:
    logger.warning("Payment declined for order %s: %s", order.id, e)
    raise OrderFailedError(
        f"Payment declined for order {order.id}: {e.decline_reason}"
    ) from e
except InventoryError as e:
    logger.error("Inventory check failed for order %s", order.id, exc_info=True)
    raise OrderFailedError(
        f"Could not verify inventory for order {order.id}"
    ) from e
```

### Create domain-specific exception hierarchies

**❌ BAD:**
```python
raise ValueError("User not found")
raise ValueError("Invalid email")
raise ValueError("Duplicate username")
# Caller can't distinguish these
```

**✅ GOOD:**
```python
class UserError(Exception): pass
class UserNotFoundError(UserError): pass
class InvalidEmailError(UserError): pass
class DuplicateUsernameError(UserError): pass

# Caller catches what it can handle
try:
    create_user(data)
except DuplicateUsernameError:
    return {"error": "Username already taken"}, 409
except InvalidEmailError:
    return {"error": "Invalid email format"}, 422
```

---

## Separation of Concerns

### Controllers orchestrate, services implement

**❌ BAD — Business logic in the controller:**
```python
@app.route("/orders", methods=["POST"])
def create_order():
    items = request.json["items"]
    total = sum(item["price"] * item["qty"] for item in items)
    if total > 10000:
        discount = total * 0.1
        total -= discount
    tax = total * 0.08
    db.execute("INSERT INTO orders ...", [total, tax])
    send_email(request.user.email, f"Order total: ${total + tax}")
    return {"total": total + tax}
```

**✅ GOOD — Controller delegates to services:**
```python
@app.route("/orders", methods=["POST"])
def create_order():
    order = order_service.create(
        items=request.json["items"],
        user=request.user,
    )
    return {"total": order.total}
```
*Why it's better*: The same order logic can now be called from a CLI, a
background job, or a test — without an HTTP request.

---

## Composition vs Inheritance

### Favour "has-a" over "is-a"

**❌ BAD — Inheriting for code reuse:**
```python
class EmailSender(HTTPClient):
    def send(self, to, subject, body):
        self.post("https://api.mailgun.net/...", data={...})
```
*Why it's bad*: `EmailSender` is not an `HTTPClient`. It *uses* one. Inheriting
gives `EmailSender` every method of `HTTPClient` (`.get()`, `.put()`, `.delete()`)
that make no sense for sending email.

**✅ GOOD — Composition via a field:**
```python
class EmailSender:
    def __init__(self, http: HTTPClient):
        self.http = http

    def send(self, to, subject, body):
        self.http.post("https://api.mailgun.net/...", data={...})
```
*Why it's better*: `EmailSender` exposes only `send()`. The HTTP client is an
implementation detail, swappable in tests, invisible to callers.

---

## Pattern Misuse Cheat Sheet

| Pattern | When it's right | When it's wrong |
|---------|----------------|-----------------|
| **Singleton** | Truly global resource (connection pool, config) | Stateless services, anything that needs testing |
| **Factory** | 5+ types, runtime selection, open/closed extension | 2 types with a simple if/else |
| **Observer** | 1-to-many decoupled notification | 1-to-1 direct call wrapped in events |
| **Strategy** | Multiple interchangeable algorithms at runtime | One algorithm with no plan for a second |
| **Repository** | Custom query abstraction over raw SQL | Wrapping an ORM that already provides this |
| **Abstract class** | Shared contract with 3+ implementations | Single implementation, no planned extension |
