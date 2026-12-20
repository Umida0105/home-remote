enum DeviceCategory {
  tv,
  ac,
  led,
  fan,
  projector,
  audio;

  static DeviceCategory fromId(String id) => values.byName(id);
}
