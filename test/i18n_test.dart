import 'package:flutter_test/flutter_test.dart';
import 'package:son_gun/i18n.dart';
import 'package:son_gun/models.dart';
import 'package:son_gun/turkey.dart';

void main() {
  tearDown(() => lang.value = 'tr');

  test('Türkçe kaynak metni aynen döner', () {
    expect(L('Kaydet'), 'Kaydet');
    expect(L('{0} kayıt', [5]), '5 kayıt');
  });

  test('Çeviri ve çoğul ekler', () {
    lang.value = 'en';
    expect(L('Kaydet'), 'Save');
    expect(L('{0} kayıt', [1]), '1 item');
    expect(L('{0} kayıt', [4]), '4 items');
    expect(L('gün kaldı', [1]), 'day left');
    lang.value = 'ru';
    expect(L('{0} kayıt', [1]), '1 запись');
    expect(L('{0} kayıt', [3]), '3 записи');
    expect(L('{0} kayıt', [11]), '11 записей');
    expect(L('{0} kayıt', [21]), '21 запись');
    expect(L('Ücretsiz deneme: {0} gün kaldı', [27]), 'Пробный период: осталось 27 дней');
    lang.value = 'de';
    expect(L('{0} kayıt', [2]), '2 Einträge');
    expect(fmtDate(DateTime(2026, 12, 14)), '14. Dezember 2026');
  });

  test('Başka dildeki hazır başlık doğru bağlantıyı bulur', () {
    lang.value = 'en';
    final it = Item(id: '1', kind: Kind.belge, title: L('Araç muayenesi'));
    expect(canonTr(it.title), 'Araç muayenesi');
    expect(renewLinkFor(it)?.url, 'https://www.tuvturk.com.tr');
    final ik = Item(id: '2', kind: Kind.belge, title: L('İkamet izni'));
    expect(renewLinkFor(ik)?.url, 'https://e-ikamet.goc.gov.tr');
  });
}
