Uri appointmentMapUri(String location) => Uri.parse(
  'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(location)}',
);
