import 'package:material_ui/material_ui.dart';

import '../empty_copy.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'transactions/history_review.dart';
import 'transactions/ledger.dart';

class LancamentosPage extends StatefulWidget {
  const LancamentosPage({super.key});
  @override
  State<LancamentosPage> createState() => _LancamentosPageState();
}

class _LancamentosPageState extends State<LancamentosPage> {
  String q = '';
  String? cls;
  String type = 'todos';

  bool get _filtered => q.trim().isNotEmpty || cls != null || type != 'todos';

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return st.privacy.present<Widget>(
      neutral: Scaffold(
        body: ListView(
          children: [
            const ListTile(
              leading: Icon(Icons.lock_outline),
              title: Text('Lançamentos protegidos'),
              subtitle: Text('Desative a máscara para consultar os registros.'),
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Buscar por ticker'),
              onChanged: (value) => setState(() => q = value),
            ),
            CntEmptyState(
              title: _filtered
                  ? emptyLancamentosFiltro.title
                  : emptyLancamentosVazio.title,
              subtitle: _filtered
                  ? emptyLancamentosFiltro.subtitle
                  : emptyLancamentosVazio.subtitle,
              icon: Icons.lock_outline,
            ),
          ],
        ),
      ),
      financial: () => _ledger(st, context),
    );
  }

  Widget _ledger(AppState st, BuildContext context) {
    final p = context.cnt;
    final query = q.trim().toUpperCase();
    final list = st.txnsDesc
        .where((t) => t.type == 'compra' || t.type == 'venda')
        .where(
          (t) =>
              query.isEmpty ||
              t.ticker.toUpperCase().contains(query) ||
              (t.notes ?? '').toUpperCase().contains(query),
        )
        .where((t) => cls == null || t.assetClass == cls)
        .where((t) => type == 'todos' || t.type == type)
        .toList();
    double buys = 0, sells = 0;
    for (final t in list) {
      final v = t.total * (t.currency == 'USD' ? st.fx : 1);
      t.isBuy ? buys += v : sells += v;
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_rounded),
        label: const Text('Novo Lançamento'),
        onPressed: () => showNovoLancamento(context),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                cntGutter(context),
                cntWide(context) ? 24 : 12,
                cntGutter(context),
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Lançamentos',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: p.text,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => reviewHistory(context),
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Importar histórico'),
                      ),
                    ],
                  ),
                  Text(
                    'Operações internas · totais em BRL com câmbio atual',
                    style: TextStyle(fontSize: 12.5, color: p.muted),
                  ),
                  const SizedBox(height: 12),
                  const ContributionMatrix(),
                  TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded),
                      hintText: 'Buscar por ticker ou observação',
                    ),
                    onChanged: (v) => setState(() => q = v),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _chip(null, 'Todas', context.cnt.textSecondary),
                        for (final c in st.classes)
                          _chip(c, metaOf(c).label, context.cnt.classColor(c)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 'todos', label: Text('Todos')),
                        ButtonSegment(value: 'compra', label: Text('Compras')),
                        ButtonSegment(value: 'venda', label: Text('Vendas')),
                      ],
                      selected: {type},
                      onSelectionChanged: (v) => setState(() => type = v.first),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        '${qty(list.length)} resultados',
                        style: TextStyle(
                          fontSize: 12,
                          color: p.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          Text(
                            'Compras ${brlCompact(buys)}',
                            style: numStyle(
                              context,
                              size: 12,
                              color: context.cnt.positive,
                            ),
                          ),
                          Text(
                            'Vendas ${brlCompact(sells)}',
                            style: numStyle(
                              context,
                              size: 12,
                              color: context.cnt.negative,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          if (list.isEmpty)
            SliverToBoxAdapter(
              child: CntEmptyState(
                title: _filtered
                    ? emptyLancamentosFiltro.title
                    : emptyLancamentosVazio.title,
                subtitle: _filtered
                    ? emptyLancamentosFiltro.subtitle
                    : emptyLancamentosVazio.subtitle,
                icon: Icons.receipt_long_outlined,
              ),
            )
          else ...[
            if (MediaQuery.sizeOf(context).width >= 1024)
              const SliverToBoxAdapter(child: TradeRow()),
            SliverList.builder(
              itemCount: list.length,
              itemBuilder: (_, i) {
                final t = list[i];
                if (MediaQuery.sizeOf(context).width >= 1024) {
                  return TradeRow(trade: t);
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (i == 0 || list[i - 1].date != t.date)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          cntGutter(context),
                          12,
                          0,
                          0,
                        ),
                        child: Text(
                          dateBr(t.date),
                          style: TextStyle(
                            color: p.muted,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    TxnTile(t),
                    Divider(height: 1, indent: 64, color: p.border),
                  ],
                );
              },
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 112)),
        ],
      ),
    );
  }

  Widget _chip(String? c, String label, Color color) {
    final sel = cls == c;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: sel,
        showCheckmark: false,
        selectedColor: color.withValues(alpha: .2),
        side: BorderSide(color: sel ? color : context.cnt.border),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: sel ? color : context.cnt.muted,
        ),
        onSelected: (_) => setState(() => cls = c),
      ),
    );
  }
}

void showNovoLancamento(BuildContext context) {
  if (AppScope.of(context).privacy.masked) return;
  if (MediaQuery.sizeOf(context).width >= 600) {
    showDialog<void>(
      context: context,
      builder: (_) =>
          const Dialog(child: SizedBox(width: 520, child: _NovoForm())),
    );
    return;
  }
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.cnt.surfaceCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: const _NovoForm(),
    ),
  );
}

class _NovoForm extends StatefulWidget {
  const _NovoForm();
  @override
  State<_NovoForm> createState() => _NovoFormState();
}

class _NovoFormState extends State<_NovoForm> {
  final ticker = TextEditingController();
  final qtyC = TextEditingController();
  final price = TextEditingController();
  final notes = TextEditingController();
  String cls = 'acoes_br';
  String type = 'compra';
  DateTime date = DateTime.now();
  String? err;

  @override
  void dispose() {
    for (final c in [ticker, qtyC, price, notes]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get balance => isBalanceClass(cls);
  String get currency => cls == 'stocks_eua' ? 'USD' : 'BRL';

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final p = context.cnt;
    final q = parseNum(qtyC.text) ?? 0;
    final pr = balance ? 1.0 : (parseNum(price.text) ?? 0);
    final total = q * pr;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4.5,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const SectionHeader(
            'Novo Lançamento',
            subtitle: 'Atualiza a carteira local no aparelho',
            icon: Icons.add_card_rounded,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: 'compra',
                label: Text('Compra'),
                icon: Icon(Icons.add_rounded),
              ),
              ButtonSegment(
                value: 'venda',
                label: Text('Venda'),
                icon: Icon(Icons.remove_rounded),
              ),
            ],
            selected: {type},
            onSelectionChanged: (v) => setState(() => type = v.first),
          ),
          const SizedBox(height: 12),
          Autocomplete<String>(
            optionsBuilder: (v) {
              final t = v.text.trim().toUpperCase();
              if (t.isEmpty) return const Iterable<String>.empty();
              return st.allTickers
                  .where((x) => x.toUpperCase().startsWith(t))
                  .take(8);
            },
            onSelected: (v) => setState(() {
              ticker.text = v;
              cls = st.classOfTicker(v) ?? cls;
            }),
            fieldViewBuilder: (ctx, ctl, focus, onSubmit) => TextField(
              controller: ctl,
              focusNode: focus,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Ticker / ativo',
                prefixIcon: Icon(Icons.sell_outlined),
              ),
              onChanged: (v) => setState(() {
                ticker.text = v.trim().toUpperCase();
                final c = st.classOfTicker(ticker.text);
                if (c != null) cls = c;
              }),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey(cls),
            initialValue: cls,
            decoration: const InputDecoration(labelText: 'Classe'),
            dropdownColor: p.card,
            items: [
              for (final c in classOrder)
                DropdownMenuItem(value: c, child: Text(metaOf(c).label)),
            ],
            onChanged: (v) => setState(() => cls = v ?? cls),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: qtyC,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: balance ? 'Valor (R\$)' : 'Quantidade',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              if (!balance) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Preço unitário',
                      prefixText: currency == 'USD' ? 'US\$ ' : 'R\$ ',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: date,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (d != null) setState(() => date = d);
            },
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Data',
                prefixIcon: Icon(Icons.event_rounded),
              ),
              child: Text(
                dateBr(isoDate(date)),
                style: numStyle(context, size: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: notes,
            decoration: const InputDecoration(
              labelText: 'Observação (opcional)',
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.cardHi,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Text('Total', style: TextStyle(color: p.muted)),
                Expanded(
                  child: Text(
                    total.isFinite ? money(total, currency) : 'N/D',
                    textAlign: TextAlign.end,
                    style: numStyle(
                      context,
                      size: 18,
                      w: FontWeight.w800,
                      color: type == 'compra'
                          ? context.cnt.positive
                          : context.cnt.negative,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (err != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(err!, style: TextStyle(color: context.cnt.negative)),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: context.cnt.primary,
              foregroundColor: context.cnt.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.check_rounded),
            label: const Text(
              'Salvar lançamento',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            onPressed: () {
              final t = ticker.text.trim().toUpperCase();
              if (t.isEmpty) return setState(() => err = 'Informe o ticker.');
              if (!q.isFinite || q <= 0) {
                return setState(
                  () => err = balance
                      ? 'Informe o valor.'
                      : 'Informe a quantidade.',
                );
              }
              if (!total.isFinite || pr <= 0) {
                return setState(() => err = 'Informe o preço unitário.');
              }
              final existing = st.classOfTicker(t);
              if (existing != null && existing != cls) {
                return setState(
                  () => err = 'Confira a classe do ativo existente.',
                );
              }
              st.addTransaction(
                Txn(
                  date: isoDate(date),
                  ticker: t,
                  assetClass: cls,
                  type: type,
                  quantity: q,
                  unitPrice: pr,
                  totalAmount: total,
                  currency: currency,
                  source: 'App Comprei no Topo',
                  notes: notes.text.trim().isEmpty ? null : notes.text.trim(),
                ),
              );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Lançamento salvo: ${type == 'compra' ? 'compra' : 'venda'} de $t',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
