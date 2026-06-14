import 'package:excel/excel.dart';

import '../../domain/entities/category.dart';
import '../../domain/entities/friend.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/user_settings.dart';

/// Builds a human-readable `.xlsx` workbook of the user's data (one sheet per
/// entity). This is a view/export format only — import remains JSON.
abstract final class ExcelExporter {
  static CellValue _t(String v) => TextCellValue(v);
  static CellValue _d(double v) => DoubleCellValue(v);

  /// Name of the hidden sheet that carries the lossless JSON used for import.
  static const _backupSheet = 'SpendlyBackup';

  static List<int> toBytes({
    required List<Transaction> transactions,
    required List<Category> categories,
    required List<Friend> friends,
    required List<Goal> goals,
    required UserSettings settings,
    required String backupJson,
  }) {
    final excel = Excel.createExcel();
    final catName = {for (final c in categories) c.id: c.name};
    final friendName = {for (final f in friends) f.id: f.name};

    // ── Transactions ──────────────────────────────────────────────────────
    final tx = excel['Transactions'];
    tx.appendRow([
      _t('Date'),
      _t('Title'),
      _t('Amount'),
      _t('Currency'),
      _t('Type'),
      _t('Category'),
      _t('Payment Mode'),
      _t('Note'),
      _t('Split'),
    ]);
    final sorted = [...transactions]..sort((a, b) => b.date.compareTo(a.date));
    for (final t in sorted) {
      final split = t.splitDetails.map((s) {
        final name = friendName[s.friendId] ?? 'Friend';
        final dir = s.owedByUser ? 'you owe' : 'owes you';
        final settled = s.isSettled ? ' (settled)' : '';
        return '$name $dir ${s.friendShareAmount.amount.toStringAsFixed(2)}$settled';
      }).join('; ');
      tx.appendRow([
        _t(t.date.toIso8601String()),
        _t(t.title),
        _d(t.amount.amount),
        _t(t.amount.currency),
        _t(t.type.name),
        _t(catName[t.categoryId] ?? t.categoryId),
        _t(t.paymentMode),
        _t(t.note),
        _t(split),
      ]);
    }

    // ── Friends ───────────────────────────────────────────────────────────
    final fr = excel['Friends'];
    fr.appendRow([_t('Name'), _t('UPI ID'), _t('Phone'), _t('In Friends List')]);
    for (final f in friends) {
      fr.appendRow([
        _t(f.name),
        _t(f.upiId ?? ''),
        _t(f.phone ?? ''),
        _t(f.isSaved ? 'Yes' : 'No'),
      ]);
    }

    // ── Categories ────────────────────────────────────────────────────────
    final ca = excel['Categories'];
    ca.appendRow([_t('Name'), _t('Type'), _t('Active'), _t('Budget Limit')]);
    for (final c in categories) {
      ca.appendRow([
        _t(c.name),
        _t(c.applicableType.name),
        _t(c.isActive ? 'Yes' : 'No'),
        c.budget == null ? _t('') : _d(c.budget!.limit),
      ]);
    }

    // ── Goals ─────────────────────────────────────────────────────────────
    final go = excel['Goals'];
    go.appendRow([_t('Title'), _t('Target'), _t('Saved')]);
    for (final g in goals) {
      go.appendRow([
        _t(g.title),
        _d(g.targetAmount.amount),
        _d(g.savedAmount.amount),
      ]);
    }

    // ── Settings ──────────────────────────────────────────────────────────
    final se = excel['Settings'];
    se.appendRow([_t('Setting'), _t('Value')]);
    se.appendRow([_t('Name'), _t(settings.userName)]);
    se.appendRow([_t('Currency'), _t(settings.currency)]);
    se.appendRow([_t('Monthly Budget'), _d(settings.overallBudget.limit)]);
    se.appendRow([_t('Savings Goal'), _d(settings.monthlySavingsGoal)]);
    se.appendRow([_t('Dark Mode'), _t(settings.isDarkMode ? 'Yes' : 'No')]);
    se.appendRow([_t('Theme'), _t(settings.themePalette)]);

    // Hidden round-trip data: the full lossless backup JSON, so importing this
    // .xlsx restores exactly like a JSON backup. The readable sheets above are
    // just for viewing.
    final backup = excel[_backupSheet];
    backup.appendRow([_t('DO NOT EDIT — Spendly restore data')]);
    backup.appendRow([_t(backupJson)]);

    // Drop the auto-created default sheet.
    excel.delete('Sheet1');

    return excel.encode() ?? <int>[];
  }

  /// Reads the embedded lossless backup JSON from a Spendly `.xlsx`, or null if
  /// the workbook wasn't produced by Spendly.
  static String? readBackupJson(List<int> bytes) {
    final excel = Excel.decodeBytes(bytes);
    final sheet = excel.tables[_backupSheet];
    if (sheet == null || sheet.rows.length < 2) return null;
    final cell = sheet.rows[1].isNotEmpty ? sheet.rows[1][0]?.value : null;
    if (cell is TextCellValue) return cell.value.text;
    return cell?.toString();
  }
}
