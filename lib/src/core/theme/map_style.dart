/// Google Maps style: near-black land, faint roads and labels, so lime and
/// lilac stand out.
const String fbMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#151515"}]},
  {"elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#77746e"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#151515"}]},
  {"featureType":"administrative","elementType":"geometry","stylers":[{"visibility":"off"}]},
  {"featureType":"poi","stylers":[{"visibility":"off"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#262626"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#303030"}]},
  {"featureType":"transit","stylers":[{"visibility":"off"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0b0b0b"}]}
]
''';
