// Banking System OOP Challenge — Dart

import 'package:meta/meta.dart';

// ---------------------------
// Errors & shared primitives
// ---------------------------
class BankException implements Exception {
  final String message;
  BankException(this.message);
  @override
  String toString() => 'BankException: $message';
}

class Transaction {
  final DateTime timestamp;
  final String type; // "DEPOSIT", "WITHDRAW", "TRANSFER_IN", "TRANSFER_OUT", "FEE", "INTEREST"
  final double amount;
  final double resultingBalance;
  final String note;

  Transaction({
    required this.type,
    required this.amount,
    required this.resultingBalance,
    this.note = '',
  }) : timestamp = DateTime.now();

  @override
  String toString() =>
      '[${timestamp.toIso8601String()}] $type: \$${amount.toStringAsFixed(2)} '
      '→ balance \$${resultingBalance.toStringAsFixed(2)}'
      '${note.isNotEmpty ? " ($note)" : ""}';
}

// ---------------------------
// Abstraction & Encapsulation
// ---------------------------

/// Interface/abstract class for interest-bearing accounts.
abstract class InterestBearing {
  double get interestRate; // e.g., 0.02 for 2%
  void applyMonthlyInterest();
}

/// Abstract base class demonstrating Abstraction + Encapsulation.
abstract class BankAccount {
  // Private state (encapsulation)
  final String _accountNumber;
  String _holderName;
  double _balance;

  final List<Transaction> _history = [];

  BankAccount({
    required String accountNumber,
    required String holderName,
    double openingBalance = 0.0,
  })  : _accountNumber = accountNumber,
        _holderName = _validateName(holderName),
        _balance = _validateAmount(openingBalance);

  // ----- Encapsulated getters/setters -----
  String get accountNumber => _accountNumber;

  String get holderName => _holderName;
  set holderName(String value) {
    _holderName = _validateName(value);
  }

  double get balance => _balance;

  List<Transaction> get history => List.unmodifiable(_history);

  // ----- Abstract API (Abstraction) -----
  void deposit(double amount);
  void withdraw(double amount);

  // ----- Common helpers for subclasses -----
  static String _validateName(String name) {
    if (name.trim().isEmpty) {
      throw BankException('Account holder name cannot be empty.');
    }
    return name.trim();
  }

  static double _validateAmount(double amount) {
    if (amount.isNaN || amount.isInfinite) {
      throw BankException('Amount must be a finite number.');
    }
    return amount;
  }

  @protected
  void record(Transaction tx) => _history.add(tx);

  @protected
  void credit(double amount, {String note = '', String type = 'DEPOSIT'}) {
    if (amount <= 0) throw BankException('Deposit amount must be positive.');
    _balance += amount;
    record(Transaction(
      type: type,
      amount: amount,
      resultingBalance: _balance,
      note: note,
    ));
  }

  @protected
  void debit(double amount, {String note = '', String type = 'WITHDRAW'}) {
    if (amount <= 0) throw BankException('Withdrawal amount must be positive.');
    _balance -= amount;
    record(Transaction(
      type: type,
      amount: amount,
      resultingBalance: _balance,
      note: note,
    ));
  }

  /// Display account info
  void displayInfo() {
    print('--- ${runtimeType.toString()} ---');
    print('Account#: $accountNumber');
    print('Holder  : $holderName');
    print('Balance : \$${balance.toStringAsFixed(2)}');
    print('Transactions: ${history.length}');
  }

  @override
  String toString() =>
      '${runtimeType}($accountNumber, $holderName, \$${balance.toStringAsFixed(2)})';
}

// ---------------------------
// Concrete Accounts (Inheritance + Polymorphism)
// ---------------------------

class SavingsAccount extends BankAccount implements InterestBearing {
  static const double minBalance = 500.0;
  static const int monthlyWithdrawalLimit = 3;
  @override
  final double interestRate = 0.02; // 2%

  int _withdrawalsThisMonth = 0;
  int _lastMonth = DateTime.now().month;
  int _lastYear = DateTime.now().year;

  SavingsAccount({
    required super.accountNumber,
    required super.holderName,
    double openingBalance = 0.0,
  }) : super(openingBalance: openingBalance) {
    if (balance < minBalance) {
      throw BankException(
          'SavingsAccount requires a minimum opening balance of \$${minBalance.toStringAsFixed(2)}.');
    }
  }

  void _maybeResetMonthlyCounter() {
    final now = DateTime.now();
    if (now.month != _lastMonth || now.year != _lastYear) {
      _withdrawalsThisMonth = 0;
      _lastMonth = now.month;
      _lastYear = now.year;
    }
  }

  @override
  void deposit(double amount) {
    credit(amount);
  }

  @override
  void withdraw(double amount) {
    _maybeResetMonthlyCounter();
    if (_withdrawalsThisMonth >= monthlyWithdrawalLimit) {
      throw BankException(
          'SavingsAccount exceeded monthly withdrawal limit ($monthlyWithdrawalLimit).');
    }
    if (balance - amount < minBalance) {
      throw BankException(
          'SavingsAccount must maintain a minimum balance of \$${minBalance.toStringAsFixed(2)}.');
    }
    debit(amount);
    _withdrawalsThisMonth++;
  }

  @override
  void applyMonthlyInterest() {
    final interest = balance * interestRate / 12.0;
    if (interest > 0) {
      credit(interest, type: 'INTEREST', note: 'Monthly interest @ 2% APR');
    }
  }
}

class CheckingAccount extends BankAccount {
  static const double overdraftFee = 35.0;

  CheckingAccount({
    required super.accountNumber,
    required super.holderName,
    double openingBalance = 0.0,
  }) : super(openingBalance: openingBalance);

  @override
  void deposit(double amount) {
    credit(amount);
  }

  @override
  void withdraw(double amount) {
    final preBalance = balance;
    debit(amount);
    if (balance < 0) {
      // Apply overdraft fee once per event that drives it below 0
      debit(overdraftFee, type: 'FEE', note: 'Overdraft fee');
      // If you want to forbid going negative at all, throw instead.
      // throw BankException('Insufficient funds.');
    }
    // Optional note when crossing from >=0 to <0
    if (preBalance >= 0 && balance < 0) {
      // could log a note
    }
  }
}

class PremiumAccount extends BankAccount implements InterestBearing {
  static const double minBalance = 10000.0;
  @override
  final double interestRate = 0.05; // 5%

  PremiumAccount({
    required super.accountNumber,
    required super.holderName,
    double openingBalance = 0.0,
  }) : super(openingBalance: openingBalance) {
    if (balance < minBalance) {
      throw BankException(
          'PremiumAccount requires a minimum opening balance of \$${minBalance.toStringAsFixed(2)}.');
    }
  }

  @override
  void deposit(double amount) {
    credit(amount);
  }

  @override
  void withdraw(double amount) {
    if (balance - amount < minBalance) {
      throw BankException(
          'PremiumAccount must maintain a minimum balance of \$${minBalance.toStringAsFixed(2)}.');
    }
    debit(amount);
  }

  @override
  void applyMonthlyInterest() {
    final interest = balance * interestRate / 12.0;
    if (interest > 0) {
      credit(interest, type: 'INTEREST', note: 'Monthly interest @ 5% APR');
    }
  }
}

// ---------------------------
// Extension: StudentAccount
// ---------------------------

class StudentAccount extends BankAccount {
  static const double maxBalance = 5000.0;

  StudentAccount({
    required super.accountNumber,
    required super.holderName,
    double openingBalance = 0.0,
  }) : super(openingBalance: openingBalance) {
    if (balance > maxBalance) {
      throw BankException(
          'StudentAccount maximum opening balance is \$${maxBalance.toStringAsFixed(2)}.');
    }
  }

  @override
  void deposit(double amount) {
    if (balance + amount > maxBalance) {
      throw BankException(
          'StudentAccount balance cannot exceed \$${maxBalance.toStringAsFixed(2)}.');
    }
    credit(amount);
  }

  @override
  void withdraw(double amount) {
    // No fees, but do not allow going negative (typical student-friendly behavior)
    if (amount > balance) {
      throw BankException('Insufficient funds in StudentAccount.');
    }
    debit(amount);
  }
}

// ---------------------------
// Bank (aggregation + polymorphism)
// ---------------------------

class Bank {
  final String name;
  final Map<String, BankAccount> _accounts = {};

  Bank(this.name);

  T createAccount<T extends BankAccount>(T account) {
    if (_accounts.containsKey(account.accountNumber)) {
      throw BankException('Duplicate account number: ${account.accountNumber}');
    }
    _accounts[account.accountNumber] = account;
    return account;
  }

  BankAccount findAccount(String accountNumber) {
    final acct = _accounts[accountNumber];
    if (acct == null) {
      throw BankException('Account not found: $accountNumber');
    }
    return acct;
  }

  void transfer({
    required String fromAccount,
    required String toAccount,
    required double amount,
  }) {
    if (amount <= 0) throw BankException('Transfer amount must be positive.');
    final from = findAccount(fromAccount);
    final to = findAccount(toAccount);

    // Perform transfer atomically (naive version).
    try {
      from.withdraw(amount);
      // record as transfer-out for clearer history
      (from as dynamic).record(Transaction(
        type: 'TRANSFER_OUT',
        amount: amount,
        resultingBalance: from.balance,
        note: 'to $toAccount',
      ));
    } catch (e) {
      rethrow; // If withdraw fails, abort.
    }

    try {
      to.deposit(amount);
      (to as dynamic).record(Transaction(
        type: 'TRANSFER_IN',
        amount: amount,
        resultingBalance: to.balance,
        note: 'from $fromAccount',
      ));
    } catch (e) {
      // Rollback naive: put money back to "from"
      from.deposit(amount);
      (from as dynamic).record(Transaction(
        type: 'TRANSFER_ROLLBACK',
        amount: amount,
        resultingBalance: from.balance,
        note: 'deposit returned due to failure crediting $toAccount',
      ));
      rethrow;
    }
  }

  /// Apply monthly interest to all InterestBearing accounts (Savings, Premium, etc.)
  void applyMonthlyInterestAll() {
    for (final acct in _accounts.values) {
      if (acct is InterestBearing) {
        (acct as InterestBearing).applyMonthlyInterest();
      }
    }
  }

  /// Generate a simple report of all accounts
  String generateReport() {
    final buffer = StringBuffer();
    buffer.writeln('===== $name — Accounts Report =====');
    for (final acct in _accounts.values) {
      buffer.writeln(
          '${acct.runtimeType} | #${acct.accountNumber} | ${acct.holderName} | \$${acct.balance.toStringAsFixed(2)}');
    }
    return buffer.toString();
  }

  Iterable<BankAccount> get accounts => _accounts.values;
}

// ---------------------------
// Demo (optional)
// ---------------------------
void main() {
  final bank = Bank('OpenAI Community Bank');

  final sav = bank.createAccount(SavingsAccount(
    accountNumber: 'S-1001',
    holderName: 'Alice',
    openingBalance: 1200,
  ));

  final chk = bank.createAccount(CheckingAccount(
    accountNumber: 'C-2001',
    holderName: 'Bob',
    openingBalance: 100,
  ));

  final prm = bank.createAccount(PremiumAccount(
    accountNumber: 'P-3001',
    holderName: 'Carla',
    openingBalance: 20000,
  ));

  final stu = bank.createAccount(StudentAccount(
    accountNumber: 'ST-4001',
    holderName: 'Dan',
    openingBalance: 200,
  ));

  sav.deposit(300);
  sav.withdraw(200);

  chk.withdraw(150); // will trigger overdraft fee

  prm.withdraw(5000);

  bank.transfer(fromAccount: 'S-1001', toAccount: 'ST-4001', amount: 100);

  // Apply monthly interest to Savings + Premium
  bank.applyMonthlyInterestAll();

  print(bank.generateReport());

  // Show a history example
  print('\n--- History for ${sav.accountNumber} (${sav.holderName}) ---');
  for (final tx in sav.history) {
    print(tx);
  }
}
