// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart';
import 'package:quantum_pos/zatca/api.dart';
import 'package:quantum_pos/zatca/crypto.dart';
import 'package:quantum_pos/zatca/der.dart';
import 'package:quantum_pos/zatca/onboard.dart';
import 'package:quantum_pos/zatca/xml.dart';

const seller = ZSeller(
  name: 'Quantum Test Shop',
  vat: '399999999900003',
  crn: '1010010000',
  street: 'King Fahd Road',
  building: '1234',
  district: 'Al Olaya',
  city: 'Riyadh',
  postal: '12345',
);

final info = CsrInfo(
  vatNumber: seller.vat,
  orgName: seller.name,
  branch: 'Main branch',
  commonName: 'QuantumPOS-1',
  egsSerial: '1-QuantumPOS|2-Android|3-${uuidV4()}',
  address: 'Riyadh',
  category: 'Retail',
);

void main() {
  test('signature verifies with the public key', () {
    final k = ZKey.generate();
    final msg = utf8.encode('hello');
    final der = DerNode.parse(k.sign(msg)).children;
    final v = ECDSASigner(SHA256Digest())
      ..init(
          false,
          PublicKeyParameter<ECPublicKey>(
              ECPublicKey(ECCurve_secp256k1().curve.decodePoint(k.publicPoint), ECCurve_secp256k1())));
    expect(v.verifySignature(Uint8List.fromList(msg), ECSignature(der[0].bigInt, der[1].bigInt)), isTrue);
  });

  test('CSR is well-formed DER', () {
    final pem = buildCsr(ZKey.generate(), info, 'sandbox');
    final b64 = pem.replaceAll(RegExp(r'-----[A-Z ]+-----|\s'), '');
    final csr = DerNode.parse(Uint8List.fromList(base64.decode(b64)));
    expect(csr.children.length, 3);
  });

  // Talks to ZATCA's developer portal (fixed OTP 123345), so it needs internet.
  test('sandbox onboarding, compliance checks and reporting', () async {
    final api = ZatcaApi('sandbox');
    final creds = await onboard(api: api, info: info, seller: seller, otp: '123345', log: print, strict: true);
    final d = ZDoc(
      id: 'INV-1',
      uuid: uuidV4(),
      icv: 10,
      pih: firstPih,
      issued: DateTime.now(),
      lines: const [ZLine('Milk', 3, 4.35), ZLine('Bread', 1, 2)],
      rate: 15,
      buyer: 'Walk-in',
      payable: 17.31,
    );
    final s = signDoc(d, seller, creds.key, creds.cert);
    print(s.xml);
    final r = await api.report(creds.token, creds.secret, s.hash, s.uuid, s.xmlBase64);
    print('report → ${r.code} ${r.summary}');
    expect(r.errors, isEmpty);
    expect(r.warnings, isEmpty);

    // Prices entered with VAT: net prices, a discount, a service line and a
    // one-halala rounding difference to the printed total.
    final d2 = ZDoc(
      id: 'INV-2',
      uuid: uuidV4(),
      icv: 11,
      pih: s.hash,
      issued: DateTime.now(),
      lines: const [ZLine('Juice', 3, 3.04), ZLine('Service', 1, 0.87)],
      allowance: 0.87,
      rate: 15,
      payable: 10.50,
    );
    final s2 = signDoc(d2, seller, creds.key, creds.cert);
    final r2 = await api.report(creds.token, creds.secret, s2.hash, s2.uuid, s2.xmlBase64);
    print('report 2 → ${r2.code} ${r2.summary}');
    expect(r2.errors, isEmpty);
    expect(r2.warnings, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
