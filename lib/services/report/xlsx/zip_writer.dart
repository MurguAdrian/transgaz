import 'dart:convert';
import 'dart:typed_data';

/// Scriitor minimal de arhive ZIP (fisiere necomprimate), suficient pentru .xlsx.
/// Nu depinde de nicio biblioteca externa si functioneaza pe toate platformele.
class ZipWriter {
  final List<_Entry> _entries = <_Entry>[];

  static final Uint32List _crcTable = _buildCrcTable();

  static Uint32List _buildCrcTable() {
    final table = Uint32List(256);
    for (var n = 0; n < 256; n++) {
      var c = n;
      for (var k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1);
      }
      table[n] = c;
    }
    return table;
  }

  /// CRC-32 al unui sir de octeti (necesar in antetul ZIP).
  static int crc32(List<int> bytes) {
    var c = 0xFFFFFFFF;
    for (final b in bytes) {
      c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
    }
    return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }

  void addString(String name, String content) {
    addBytes(name, utf8.encode(content));
  }

  void addBytes(String name, List<int> data) {
    _entries.add(_Entry(name, Uint8List.fromList(data)));
  }

  Uint8List build() {
    final out = BytesBuilder(copy: false);
    final centralDirectory = BytesBuilder(copy: false);
    var offset = 0;

    for (final entry in _entries) {
      final nameBytes = utf8.encode(entry.name);
      final crc = crc32(entry.data);
      final size = entry.data.length;

      final local = ByteData(30);
      local.setUint32(0, 0x04034B50, Endian.little);
      local.setUint16(4, 20, Endian.little); // versiune necesara
      local.setUint16(6, 0x0800, Endian.little); // nume in UTF-8
      local.setUint16(8, 0, Endian.little); // fara compresie
      local.setUint16(10, 0, Endian.little); // ora
      local.setUint16(12, 0x0021, Endian.little); // data: 1980-01-01
      local.setUint32(14, crc, Endian.little);
      local.setUint32(18, size, Endian.little);
      local.setUint32(22, size, Endian.little);
      local.setUint16(26, nameBytes.length, Endian.little);
      local.setUint16(28, 0, Endian.little);

      out.add(local.buffer.asUint8List());
      out.add(nameBytes);
      out.add(entry.data);

      final central = ByteData(46);
      central.setUint32(0, 0x02014B50, Endian.little);
      central.setUint16(4, 20, Endian.little); // creat cu versiunea
      central.setUint16(6, 20, Endian.little); // versiune necesara
      central.setUint16(8, 0x0800, Endian.little);
      central.setUint16(10, 0, Endian.little);
      central.setUint16(12, 0, Endian.little);
      central.setUint16(14, 0x0021, Endian.little);
      central.setUint32(16, crc, Endian.little);
      central.setUint32(20, size, Endian.little);
      central.setUint32(24, size, Endian.little);
      central.setUint16(28, nameBytes.length, Endian.little);
      central.setUint16(30, 0, Endian.little); // extra
      central.setUint16(32, 0, Endian.little); // comentariu
      central.setUint16(34, 0, Endian.little); // disc
      central.setUint16(36, 0, Endian.little); // atribute interne
      central.setUint32(38, 0, Endian.little); // atribute externe
      central.setUint32(42, offset, Endian.little);

      centralDirectory.add(central.buffer.asUint8List());
      centralDirectory.add(nameBytes);

      offset += 30 + nameBytes.length + size;
    }

    final cd = centralDirectory.toBytes();
    out.add(cd);

    final end = ByteData(22);
    end.setUint32(0, 0x06054B50, Endian.little);
    end.setUint16(4, 0, Endian.little);
    end.setUint16(6, 0, Endian.little);
    end.setUint16(8, _entries.length, Endian.little);
    end.setUint16(10, _entries.length, Endian.little);
    end.setUint32(12, cd.length, Endian.little);
    end.setUint32(16, offset, Endian.little);
    end.setUint16(20, 0, Endian.little);
    out.add(end.buffer.asUint8List());

    return out.toBytes();
  }
}

class _Entry {
  _Entry(this.name, this.data);

  final String name;
  final Uint8List data;
}
