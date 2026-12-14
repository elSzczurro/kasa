import 'dart:math';
import 'package:flutter/material.dart';

void main() => runApp(const KasaApp());

class KasaApp extends StatelessWidget {
  const KasaApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kasa sklepowa',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
      ),
      home: const KasaPage(),
    );
  }
}

String zl(double v) => '${v.toStringAsFixed(2).replaceAll('.', ',')} zł';
double? parseNum(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

String fmtDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
}

class Product {
  String name;
  double price;
  Product(this.name, this.price);
}

class CartItem {
  final Product product;
  int qty;
  CartItem(this.product, this.qty);
  double get sum => product.price * qty;
}

class Customer {
  String name;
  String number;
  int points;
  Customer(this.name, this.number, this.points);
}

class KasaPage extends StatefulWidget {
  const KasaPage({super.key});
  @override
  State<KasaPage> createState() => _KasaPageState();
}

class _KasaPageState extends State<KasaPage> {
  static const double discountRate = 0.05;
  final _rnd = Random();

  // Lista startuje pusta - produkty dodajesz sam.
  final List<Product> products = [];
  final List<CartItem> cart = [];
  final List<Customer> customers = [
    Customer('Jan Kowalski', '10293847', 120),
  ];
  Customer? customer;

  double get subtotal => cart.fold(0, (s, i) => s + i.sum);
  double get discount => customer == null ? 0 : subtotal * discountRate;
  double get total => subtotal - discount;

  void _addToCart(Product p) {
    setState(() {
      final i = cart.indexWhere((c) => c.product == p);
      if (i >= 0) {
        cart[i].qty++;
      } else {
        cart.add(CartItem(p, 1));
      }
    });
  }

  void _snack(String t) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  // ---------- dodawanie / edycja produktu ----------
  Future<void> _productDialog({Product? edit}) async {
    final nameC = TextEditingController(text: edit?.name ?? '');
    final priceC = TextEditingController(
        text: edit == null
            ? ''
            : edit.price.toStringAsFixed(2).replaceAll('.', ','));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(edit == null ? 'Nowy produkt' : 'Edytuj produkt'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: nameC,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nazwa')),
          TextField(
              controller: priceC,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Cena (zł)')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Anuluj')),
          FilledButton(
              onPressed: () {
                final p = parseNum(priceC.text);
                if (nameC.text.trim().isEmpty || p == null || p <= 0) return;
                Navigator.pop(ctx, true);
              },
              child: Text(edit == null ? 'Dodaj' : 'Zapisz')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      if (edit == null) {
        products.add(Product(nameC.text.trim(), parseNum(priceC.text)!));
      } else {
        edit.name = nameC.text.trim();
        edit.price = parseNum(priceC.text)!;
      }
    });
  }

  Future<void> _productMenu(Product p) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${p.name} – ${zl(p.price)}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edytuj'),
              onTap: () => Navigator.pop(ctx, 'edit')),
          ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Usuń'),
              onTap: () => Navigator.pop(ctx, 'delete')),
        ]),
      ),
    );
    if (action == 'edit') {
      await _productDialog(edit: p);
    } else if (action == 'delete') {
      setState(() {
        cart.removeWhere((c) => c.product == p);
        products.remove(p);
      });
      }
  }

  // ---------- karta klienta ----------
  Future<void> _customerSheet() async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Karta klienta',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('Rabat ${(discountRate * 100).round()}% + 1 pkt za każdą 1 zł',
                style: Theme.of(ctx).textTheme.bodySmall),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final c in customers)
                  ListTile(
                    leading: const Icon(Icons.credit_card),
                    title: Text(c.name),
                    subtitle: Text('Nr ${c.number} • ${c.points} pkt'),
                    trailing: customer == c
                        ? const Icon(Icons.check_circle, color: Colors.teal)
                        : null,
                    onTap: () {
                      setState(() => customer = c);
                      Navigator.pop(ctx);
                    },
                  ),
              ]),
            ),
            ListTile(
              leading: const Icon(Icons.add_card),
              title: const Text('Nowa karta klienta'),
              onTap: () async {
                final nameC = TextEditingController();
                final ok = await showDialog<bool>(
                  context: ctx,
                  builder: (d) => AlertDialog(
                    title: const Text('Nowy klient'),
                    content: TextField(
                        controller: nameC,
                        decoration: const InputDecoration(
                            labelText: 'Imię i nazwisko')),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(d, false),
                          child: const Text('Anuluj')),
                      FilledButton(
                          onPressed: () => Navigator.pop(d, true),
                          child: const Text('Utwórz')),
                    ],
                  ),
                );
                if (ok == true && nameC.text.trim().isNotEmpty) {
                  final number =
                      List.generate(8, (_) => _rnd.nextInt(10)).join();
                  final c = Customer(nameC.text.trim(), number, 0);
                  customers.add(c);
                                setState(() => customer = c);
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
            ),
            if (customer != null)
              ListTile(
                leading: const Icon(Icons.person_off),
                title: const Text('Usuń klienta z paragonu'),
                onTap: () {
                  setState(() => customer = null);
                  Navigator.pop(ctx);
                },
              ),
          ]),
        );
      }),
    );
  }

  // ---------- płatność ----------
  Future<void> _pay() async {
    if (cart.isEmpty) {
      _snack('Koszyk jest pusty');
      return;
    }
    final method = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Do zapłaty: ${zl(total)}',
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ListTile(
              leading: const Icon(Icons.credit_card),
              title: const Text('Karta'),
              onTap: () => Navigator.pop(ctx, 'Karta')),
          ListTile(
              leading: const Icon(Icons.phone_android),
              title: const Text('BLIK'),
              onTap: () => Navigator.pop(ctx, 'BLIK')),
          ListTile(
              leading: const Icon(Icons.payments),
              title: const Text('Gotówka'),
              onTap: () => Navigator.pop(ctx, 'Gotówka')),
        ]),
      ),
    );
    if (method == null || !mounted) return;

    double? cashReceived;
    bool ok = false;
    if (method == 'Karta') {
      ok = await _progress('Płatność kartą',
              'Przyłóż lub włóż kartę do terminala…', Icons.contactless) ==
          true;
    } else if (method == 'BLIK') {
      final code = await _blikCode();
      if (code != null && mounted) {
        ok = await _progress('BLIK', 'Potwierdź płatność w aplikacji banku…',
                Icons.phone_android) ==
            true;
      }
    } else {
      cashReceived = await _cashDialog();
      ok = cashReceived != null;
    }
    if (!ok || !mounted) return;
    await _finish(method, cashReceived);
  }

  Future<bool?> _progress(String title, String text, IconData icon) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ProgressDialog(title: title, text: text, icon: icon),
    );
  }

  Future<String?> _blikCode() {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Kod BLIK'),
          content: TextField(
            controller: c,
            autofocus: true,
            maxLength: 6,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, letterSpacing: 6),
            decoration: const InputDecoration(hintText: '000000'),
            onChanged: (_) => setS(() {}),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Anuluj')),
            FilledButton(
                onPressed: c.text.length == 6
                    ? () => Navigator.pop(ctx, c.text)
                    : null,
                child: const Text('Zapłać')),
          ],
        ),
      ),
    );
  }

  Future<double?> _cashDialog() {
    final c = TextEditingController();
    return showDialog<double>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final got = parseNum(c.text);
        final enough = got != null && got >= total - 0.001;
        return AlertDialog(
          title: const Text('Gotówka'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Do zapłaty: ${zl(total)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            TextField(
              controller: c,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Otrzymano (zł)'),
              onChanged: (_) => setS(() {}),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 6, children: [
              for (final v in [total, 50.0, 100.0, 200.0])
                ActionChip(
                  label: Text(v == total ? 'Odliczone' : '${v.round()} zł'),
                  onPressed: () => setS(() => c.text =
                      v.toStringAsFixed(2).replaceAll('.', ',')),
                ),
            ]),
            const SizedBox(height: 8),
            Text(
              got == null
                  ? ''
                  : enough
                      ? 'Reszta: ${zl(got - total)}'
                      : 'Za mało – brakuje ${zl(total - got)}',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: enough ? Colors.green : Colors.red),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Anuluj')),
            FilledButton(
                onPressed: enough ? () => Navigator.pop(ctx, got) : null,
                child: const Text('Zatwierdź')),
          ],
        );
      }),
    );
  }

  // ---------- paragon ----------
  static const int _w = 32; // szerokość paragonu w znakach

  String _row(String l, String r) {
    final space = _w - l.length - r.length;
    return space < 1 ? '$l $r' : l + ' ' * space + r;
  }

  String _center(String t) {
    if (t.length >= _w) return t;
    return ' ' * ((_w - t.length) ~/ 2) + t;
  }

  List<String> _wrap(String t) {
    final out = <String>[];
    for (var i = 0; i < t.length; i += _w) {
      out.add(t.substring(i, min(i + _w, t.length)));
    }
    return out.isEmpty ? [''] : out;
  }

  Future<void> _finish(String method, double? cash) async {
    final now = DateTime.now();
    final earned = customer == null ? 0 : total.floor();
    if (customer != null) customer!.points += earned;

    final sep = '-' * _w;
    final r = <String>[
      _center('SKLEP'),
      _center('*** SYMULACJA ***'),
      _center('NIE JEST DOKUMENTEM'),
      fmtDate(now),
      sep,
    ];
    for (final i in cart) {
      r.addAll(_wrap(i.product.name));
      r.add(_row('  ${i.qty} x ${zl(i.product.price)}', zl(i.sum)));
    }
    r
      ..add(sep)
      ..add(_row('Suma:', zl(subtotal)));
    if (customer != null) {
      r
        ..add(_row('Rabat ${(discountRate * 100).round()}%:', '-${zl(discount)}'))
        ..addAll(_wrap('Klient: ${customer!.name}'))
        ..add(_row('Punkty:', '+$earned (${customer!.points})'));
    }
    r
      ..add('=' * _w)
      ..add(_row('DO ZAPŁATY:', zl(total)))
      ..add(_row('Płatność:', method));
    if (cash != null) {
      r
        ..add(_row('Gotówka:', zl(cash)))
        ..add(_row('Reszta:', zl(cash - total)));
    }
    r
      ..add(sep)
      ..add(_center('Dziękujemy za zakupy!'));
    final receipt = r.join('\n');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
        title: const Text('Płatność zakończona'),
        content: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            child: Text(receipt,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ),
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Nowa transakcja')),
        ],
      ),
    );
    setState(() {
      cart.clear();
      customer = null;
    });
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasa sklepowa'),
        actions: [
          IconButton(
              tooltip: 'Dodaj produkt',
              onPressed: () => _productDialog(),
              icon: const Icon(Icons.add_box_outlined)),
          IconButton(
              tooltip: 'Karta klienta',
              onPressed: _customerSheet,
              icon: Icon(customer == null
                  ? Icons.badge_outlined
                  : Icons.badge)),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Container(
            width: double.infinity,
            color: Colors.amber.shade200,
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: const Text('TRYB SYMULACJI – żadne płatności nie są realne',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
          ),
          if (customer != null)
            ListTile(
              dense: true,
              tileColor: Colors.teal.shade50,
              leading: const Icon(Icons.badge, color: Colors.teal),
              title: Text('${customer!.name} (${customer!.number})'),
              subtitle: Text('${customer!.points} pkt • rabat 5%'),
            ),
          Expanded(
            flex: 4,
            child: products.isEmpty
                ? Center(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Brak produktów',
                              style: TextStyle(fontSize: 18)),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => _productDialog(),
                            icon: const Icon(Icons.add),
                            label: const Text('Dodaj pierwszy produkt'),
                          ),
                        ]),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 130,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 1.2),
                    itemCount: products.length + 1,
                    itemBuilder: (_, i) {
                      if (i == products.length) {
                        return Card(
                          color: Colors.teal.shade50,
                          child: InkWell(
                            onTap: () => _productDialog(),
                            child: const Center(
                                child: Icon(Icons.add, size: 36)),
                          ),
                        );
                      }
                      final p = products[i];
                      return Card(
                        child: InkWell(
                          onTap: () => _addToCart(p),
                          onLongPress: () => _productMenu(p),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(p.name,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text(zl(p.price)),
                                ]),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const Divider(height: 1),
          Expanded(
            flex: 3,
            child: cart.isEmpty
                ? const Center(child: Text('Dotknij produktu, aby dodać do koszyka'))
                : ListView.builder(
                    itemCount: cart.length,
                    itemBuilder: (_, i) {
                      final it = cart[i];
                      return ListTile(
                        dense: true,
                        title: Text(it.product.name),
                        subtitle: Text(zl(it.product.price)),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => setState(() {
                              it.qty--;
                              if (it.qty <= 0) cart.removeAt(i);
                            }),
                          ),
                          Text('${it.qty}'),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => setState(() => it.qty++),
                          ),
                          SizedBox(
                              width: 72,
                              child: Text(zl(it.sum),
                                  textAlign: TextAlign.right)),
                        ]),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (discount > 0)
                        Text('Rabat: -${zl(discount)}',
                            style: const TextStyle(color: Colors.teal)),
                      Text(zl(total),
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.bold)),
                    ]),
              ),
              IconButton(
                tooltip: 'Wyczyść koszyk',
                onPressed:
                    cart.isEmpty ? null : () => setState(() => cart.clear()),
                icon: const Icon(Icons.delete_outline),
              ),
              FilledButton.icon(
                onPressed: _pay,
                icon: const Icon(Icons.point_of_sale),
                label: const Text('Zapłać'),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _ProgressDialog extends StatefulWidget {
  final String title, text;
  final IconData icon;
  const _ProgressDialog(
      {required this.title, required this.text, required this.icon});
  @override
  State<_ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends State<_ProgressDialog> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) Navigator.pop(context, true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(widget.icon, size: 48),
        const SizedBox(height: 12),
        Text(widget.text, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        const LinearProgressIndicator(),
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Anuluj')),
      ],
    );
  }
}
