// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'focus_challenge_session.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class FocusChallengeSessionAdapter extends TypeAdapter<FocusChallengeSession> {
  @override
  final typeId = 4;

  @override
  FocusChallengeSession read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FocusChallengeSession(
      id: fields[0] as String,
      durationSeconds: (fields[1] as num).toInt(),
      completedAt: fields[2] as DateTime,
      activityLabel: fields[3] as String,
      isDemoSimulated: fields[4] == null ? false : fields[4] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, FocusChallengeSession obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.durationSeconds)
      ..writeByte(2)
      ..write(obj.completedAt)
      ..writeByte(3)
      ..write(obj.activityLabel)
      ..writeByte(4)
      ..write(obj.isDemoSimulated);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusChallengeSessionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
