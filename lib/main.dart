// Flutter Home Expenses App with Signup + Email Verification (Safe Returns)
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';

// ===================== GLOBAL NAVIGATOR KEY =====================
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DBHelper.database;
  runApp(const ExpensesApp());
}

// ===================== MAIN APP =====================
class ExpensesApp extends StatelessWidget {
  const ExpensesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Home Expenses Manager',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: Colors.grey[100],
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.teal,
          elevation: 0,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            minimumSize: const Size(double.infinity, 50),
          ),
        ),
      ),
      home: const LoginPage(),
    );
  }
}

// ===================== DATABASE =====================
class DBHelper {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  static Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'expenses.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fullName TEXT NOT NULL,
            email TEXT UNIQUE NOT NULL,
            phone TEXT NOT NULL,
            password TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            userId INTEGER NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            date TEXT NOT NULL,
            note TEXT,
            FOREIGN KEY(userId) REFERENCES users(id)
          )
        ''');
      },
    );
  }
}

// ===================== MODELS =====================
class User {
  final int? id;
  final String fullName;
  final String email;
  final String phone;
  final String password;

  User({
    this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'password': password,
  };
}

class Expense {
  final int? id;
  final int userId;
  final double amount;
  final String category;
  final String date;
  final String? note;

  Expense({
    this.id,
    required this.userId,
    required this.amount,
    required this.category,
    required this.date,
    this.note,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'userId': userId,
    'amount': amount,
    'category': category,
    'date': date,
    'note': note,
  };
}

// ===================== EMAIL =====================
Future<void> sendEmail(String subject, String body) async {
  final Email email = Email(
    body: body,
    subject: subject,
    recipients: ['your_email@example.com'], // ضع ايميلك هنا
    isHTML: false,
  );
  try {
    await FlutterEmailSender.send(email);
  } catch (e) {
    debugPrint('Failed to send email: $e');
  }
}

// ===================== LOGIN PAGE =====================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  @override
  void dispose() {
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Future<void> login() async {
    final email = emailCtrl.text.trim();
    final password = passCtrl.text.trim();
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final db = await DBHelper.database;
    final data = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
    );

    if (data.isNotEmpty) {
      final userId = data.first['id'] as int;
      sendEmail('Login Alert', 'User $email logged in successfully!');
      navigatorKey.currentState?.pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => HomePage(userId: userId),
          transitionDuration: Duration.zero,
        ),
      );
    } else {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        const SnackBar(
          content: Text('Invalid credentials!'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            const SizedBox(height: 50),
            const Text(
              'Login',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: passCtrl,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: login, child: const Text('Login')),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => navigatorKey.currentState?.pushReplacement(
                PageRouteBuilder(
                  pageBuilder: (_, _, _) => const SignupPage(),
                  transitionDuration: Duration.zero,
                ),
              ),
              child: const Text('Don\'t have an account? Signup'),
            ),
          ],
        ),
      ),
    );
  }
}

// ===================== SIGNUP PAGE =====================
class SignupPage extends StatefulWidget {
  const SignupPage({super.key});
  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final confirmPassCtrl = TextEditingController();
  String verificationCode = '';

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    passCtrl.dispose();
    confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> signup() async {
    final fullName = nameCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final phone = phoneCtrl.text.trim();
    final password = passCtrl.text.trim();
    final confirmPassword = confirmPassCtrl.text.trim();

    if ([
      fullName,
      email,
      phone,
      password,
      confirmPassword,
    ].any((e) => e.isEmpty)) {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (password != confirmPassword) {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        const SnackBar(
          content: Text('Passwords do not match'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    verificationCode =
        (100000 +
                (999999 - 100000) *
                    (DateTime.now().millisecondsSinceEpoch % 1000) /
                    1000)
            .toInt()
            .toString();
    await sendEmail(
      'Verification Code',
      'Your verification code is: $verificationCode',
    );

    navigatorKey.currentState?.push(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => VerificationPage(
          fullName: fullName,
          email: email,
          phone: phone,
          password: password,
          code: verificationCode,
        ),
        transitionDuration: Duration.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            const SizedBox(height: 50),
            const Text(
              'Signup',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: passCtrl,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: confirmPassCtrl,
              decoration: const InputDecoration(labelText: 'Confirm Password'),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: signup, child: const Text('Signup')),
          ],
        ),
      ),
    );
  }
}

// ===================== VERIFICATION PAGE =====================
class VerificationPage extends StatefulWidget {
  final String fullName;
  final String email;
  final String phone;
  final String password;
  final String code;

  const VerificationPage({
    super.key,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    required this.code,
  });

  @override
  State<VerificationPage> createState() => _VerificationPageState();
}

class _VerificationPageState extends State<VerificationPage> {
  final codeCtrl = TextEditingController();

  Future<void> verify() async {
    if (codeCtrl.text.trim() != widget.code) {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        const SnackBar(
          content: Text('Invalid verification code'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final db = await DBHelper.database;
    await db.insert(
      'users',
      User(
        fullName: widget.fullName,
        email: widget.email,
        phone: widget.phone,
        password: widget.password,
      ).toMap(),
    );

    final data = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [widget.email],
    );
    final userId = data.first['id'] as int;

    navigatorKey.currentState?.pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => HomePage(userId: userId),
        transitionDuration: Duration.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Enter Verification Code',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'Code'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: verify, child: const Text('Verify')),
          ],
        ),
      ),
    );
  }
}

// ===================== HOME PAGE =====================
class HomePage extends StatefulWidget {
  final int userId;
  const HomePage({super.key, required this.userId});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Expense> expenses = [];

  @override
  void initState() {
    super.initState();
    loadExpenses();
  }

  Future<void> loadExpenses() async {
    final db = await DBHelper.database;
    final data = await db.query(
      'expenses',
      where: 'userId = ?',
      whereArgs: [widget.userId],
      orderBy: 'date DESC',
    );
    setState(() {
      expenses = data
          .map(
            (e) => Expense(
              id: e['id'] as int,
              userId: e['userId'] as int,
              amount: (e['amount'] as num).toDouble(),
              category: e['category'] as String,
              date: e['date'] as String,
              note: e['note'] != null ? e['note'] as String : null,
            ),
          )
          .toList();
    });
  }

  double get total => expenses.fold(0, (sum, e) => sum + e.amount);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home Expenses Manager')),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          await navigatorKey.currentState?.push(
            PageRouteBuilder(
              pageBuilder: (_, _, _) => AddExpensePage(userId: widget.userId),
              transitionDuration: Duration.zero,
            ),
          );
          loadExpenses();
        },
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Total: ${total.toStringAsFixed(2)} EGP',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: expenses.length,
              itemBuilder: (_, i) {
                final e = expenses[i];
                return ListTile(
                  leading: const Icon(Icons.payments),
                  title: Text('${e.amount} EGP'),
                  subtitle: Text('${e.category} • ${e.date}'),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== ADD EXPENSE PAGE =====================
class AddExpensePage extends StatefulWidget {
  final int userId;
  const AddExpensePage({super.key, required this.userId});
  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  String category = 'Food';

  @override
  void dispose() {
    amountCtrl.dispose();
    noteCtrl.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final amount = double.tryParse(amountCtrl.text);
    if (amount == null) {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid amount'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final expense = Expense(
      userId: widget.userId,
      amount: amount,
      category: category,
      date: DateTime.now().toIso8601String().split('T').first,
      note: noteCtrl.text,
    );

    final db = await DBHelper.database;
    await db.insert('expenses', expense.toMap());
    sendEmail(
      'New Expense Added',
      'User ${widget.userId} added ${expense.amount} EGP to ${expense.category}',
    );
    navigatorKey.currentState?.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Expense')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (EGP)'),
            ),
            const SizedBox(height: 10),
            DropdownButton<String>(
              value: category,
              items: ['Food', 'Bills', 'Transport', 'Rent', 'Other']
                  .map(
                    (e) => DropdownMenuItem<String>(value: e, child: Text(e)),
                  )
                  .toList(),
              onChanged: (String? v) {
                if (v != null) setState(() => category = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}
