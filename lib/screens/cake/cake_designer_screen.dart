import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../config/app_theme.dart';
import '../../backend/config/supabase_config.dart';
import '../../backend/services/commerce_service.dart';

class CakeDesignerScreen extends StatefulWidget {
  const CakeDesignerScreen({super.key});
  @override
  State<CakeDesignerScreen> createState() => _CakeDesignerScreenState();
}

class _CakeDesignerScreenState extends State<CakeDesignerScreen> {
  late final WebViewController _web;
  late final CommerceService _commerce = context.read<CommerceService>();
  bool _ready = false, _saving = false;
  int _tiers = 2;
  String _icing = 'ivory',
      _decoration = 'pearls',
      _shape = 'round',
      _texture = 'smooth';
  String _sponge = 'vainilla', _filling = 'frutos rojos';
  final Set<String> _toppings = {'perlas'};
  static const gold = AppColors.gold;
  static const colors = <String, Color>{
    'ivory': Color(0xFFF1E8D8),
    'gold': Color(0xFFC9A96E),
    'rose': Color(0xFFD99A9A),
    'chocolate': Color(0xFF56382D),
    'sage': Color(0xFF9BA88A),
  };

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF11100E))
      ..setNavigationDelegate(
        NavigationDelegate(
          // Solo se permite el HTML local; cualquier otra navegación se bloquea.
          onNavigationRequest: (request) =>
              request.url == 'about:blank' || request.url.startsWith('data:')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onPageFinished: (_) {
            if (mounted) setState(() => _ready = true);
          },
        ),
      )
      ..loadHtmlString(_html);
  }

  Future<void> _update() async {
    if (!_ready) return;
    final config = jsonEncode({
      'tiers': _tiers,
      'icing': _icing,
      'decoration': _decoration,
      'shape': _shape,
      'texture': _texture,
      'sponge': _sponge,
      'filling': _filling,
      'toppings': _toppings.toList(),
    });
    await _web.runJavaScript('window.updateCake($config);');
  }

  double get _estimate {
    const icingExtra = {
      'ivory': 0.0,
      'gold': 280.0,
      'rose': 100.0,
      'chocolate': 120.0,
      'sage': 100.0,
    };
    const toppingExtra = {
      'perlas': 120.0,
      'flores naturales': 350.0,
      'fruta': 180.0,
      'macarons': 260.0,
      'figuras': 300.0,
    };
    return 650 +
        (_tiers * 420) +
        (_shape == 'square' ? 180 : 0) +
        (icingExtra[_icing] ?? 0) +
        _toppings.fold<double>(0, (sum, t) => sum + (toppingExtra[t] ?? 0)) +
        (_texture == 'buttercream'
            ? 100
            : _texture == 'fondant'
            ? 260
            : 0) +
        (_decoration == 'flowers'
            ? 250
            : _decoration == 'gold'
            ? 180
            : 0) +
        (_filling == 'ganache'
            ? 180
            : _filling == 'queso crema'
            ? 140
            : 0);
  }

  Future<void> _save() async {
    if (!SupabaseConfig.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inicia sesión para solicitar una cotización.'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final id = await _commerce.saveDesignAndRequestQuote(
        tiers: _tiers,
        shape: _shape,
        icing: _icing,
        texture: _texture,
        sponge: _sponge,
        filling: _filling,
        toppings: [..._toppings, _decoration],
        estimate: _estimate,
        configuration: {
          'tiers': _tiers,
          'shape': _shape,
          'icing': _icing,
          'texture': _texture,
          'sponge': _sponge,
          'filling': _filling,
          'toppings': _toppings.toList(),
          'decoration': _decoration,
        },
        notes: 'Diseño generado en el personalizador 3D DAN HEE.',
      );
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Diseño #$id enviado a cotización. Revisa “Mis cotizaciones”.',
            ),
          ),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No se pudo solicitar la cotización: ${describeError(e)}',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bg,
    appBar: AppBar(
      title: const Text('Diseña tu pastel'),
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      actions: [
        TextButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.bookmark_border),
          label: const Text('Cotizar diseño'),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        Container(
          height: 320,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFF11100E),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
          ),
          child: Stack(
            children: [
              WebViewWidget(controller: _web),
              if (!_ready)
                const Center(child: CircularProgressIndicator(color: gold)),
              Positioned(
                left: 14,
                bottom: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'VISTA 3D INTERACTIVA',
                    style: TextStyle(
                      color: gold,
                      fontSize: 10,
                      letterSpacing: 1.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _heading('01', 'Estructura'),
        const SizedBox(height: 12),
        _panel(
          'Niveles',
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _round(
                Icons.remove,
                _tiers > 1
                    ? () {
                        setState(() => _tiers--);
                        _update();
                      }
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '$_tiers',
                  style: const TextStyle(color: AppColors.cream, fontSize: 18),
                ),
              ),
              _round(
                Icons.add,
                _tiers < 4
                    ? () {
                        setState(() => _tiers++);
                        _update();
                      }
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _panel(
          'Forma',
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _choice('Redondo', 'round', _shape, (v) {
                setState(() => _shape = v);
                _update();
              }),
              _choice('Cuadrado', 'square', _shape, (v) {
                setState(() => _shape = v);
                _update();
              }),
              _choice('Hexagonal', 'hexagon', _shape, (v) {
                setState(() => _shape = v);
                _update();
              }),
              _choice('Corazón', 'heart', _shape, (v) {
                setState(() => _shape = v);
                _update();
              }),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _heading('02', 'Cobertura'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: colors.entries
              .map(
                (e) => InkWell(
                  onTap: () {
                    setState(() => _icing = e.key);
                    _update();
                  },
                  borderRadius: BorderRadius.circular(13),
                  child: Container(
                    width: 82,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: _icing == e.key ? gold : AppColors.border,
                        width: _icing == e.key ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          height: 32,
                          decoration: BoxDecoration(
                            color: e.value,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          e.key,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 22),
        _heading('03', 'Bizcocho y relleno'),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _sponge,
          decoration: const InputDecoration(labelText: 'Bizcocho'),
          items: const [
            DropdownMenuItem(value: 'vainilla', child: Text('Vainilla')),
            DropdownMenuItem(value: 'chocolate', child: Text('Chocolate')),
            DropdownMenuItem(value: 'red velvet', child: Text('Red velvet')),
            DropdownMenuItem(value: 'almendra', child: Text('Almendra')),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _sponge = v);
          },
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _filling,
          decoration: const InputDecoration(labelText: 'Relleno'),
          items: const [
            DropdownMenuItem(
              value: 'frutos rojos',
              child: Text('Frutos rojos'),
            ),
            DropdownMenuItem(value: 'ganache', child: Text('Ganache')),
            DropdownMenuItem(value: 'queso crema', child: Text('Queso crema')),
            DropdownMenuItem(
              value: 'dulce de leche',
              child: Text('Dulce de leche'),
            ),
            DropdownMenuItem(
              value: 'crema pastelera',
              child: Text('Crema pastelera'),
            ),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _filling = v);
          },
        ),
        const SizedBox(height: 22),
        _heading('04', 'Textura'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            _choice('Lisa', 'smooth', _texture, (v) {
              setState(() => _texture = v);
              _update();
            }),
            _choice('Buttercream', 'buttercream', _texture, (v) {
              setState(() => _texture = v);
              _update();
            }),
            _choice('Fondant', 'fondant', _texture, (v) {
              setState(() => _texture = v);
              _update();
            }),
          ],
        ),
        const SizedBox(height: 22),
        _heading('05', 'Decoración'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _choice('Perlas', 'pearls', _decoration, (v) {
              setState(() => _decoration = v);
              _update();
            }),
            _choice('Flores', 'flowers', _decoration, (v) {
              setState(() => _decoration = v);
              _update();
            }),
            _choice('Dorado', 'gold', _decoration, (v) {
              setState(() => _decoration = v);
              _update();
            }),
            _choice('Minimal', 'minimal', _decoration, (v) {
              setState(() => _decoration = v);
              _update();
            }),
          ],
        ),
        const SizedBox(height: 22),
        _heading('06', 'Detalles extra'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              ['perlas', 'flores naturales', 'fruta', 'macarons', 'figuras']
                  .map(
                    (t) => FilterChip(
                      label: Text(t),
                      selected: _toppings.contains(t),
                      onSelected: (v) {
                        setState(
                          () => v ? _toppings.add(t) : _toppings.remove(t),
                        );
                        _update();
                      },
                      selectedColor: gold,
                      backgroundColor: AppColors.surface2,
                      labelStyle: TextStyle(
                        color: _toppings.contains(t)
                            ? AppColors.bg
                            : AppColors.text,
                      ),
                    ),
                  )
                  .toList(),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            'Estimación inicial: \$${_estimate.toStringAsFixed(2)} MXN. El repostero confirmará el precio final y disponibilidad. No se realiza ningún cobro en esta etapa.',
            style: TextStyle(color: AppColors.muted, height: 1.5, fontSize: 12),
          ),
        ),
      ],
    ),
  );

  Widget _heading(String n, String t) => Row(
    children: [
      Text(
        n,
        style: const TextStyle(color: gold, letterSpacing: 2, fontSize: 11),
      ),
      const SizedBox(width: 10),
      Text(
        t,
        style: const TextStyle(
          color: AppColors.cream,
          fontSize: 21,
          fontFamily: 'Cormorant Garamond',
        ),
      ),
    ],
  );
  
Widget _panel(String title, Widget child) => LayoutBuilder(
  builder: (context, constraints) {
    final isNarrow = constraints.maxWidth < 480;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: isNarrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: AppColors.text),
                ),
                const SizedBox(height: 10),
                child,
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: AppColors.text),
                ),
                Flexible(child: child),
              ],
            ),
    );
  },
);
  Widget _round(IconData icon, VoidCallback? fn) => IconButton(
    onPressed: fn,
    style: IconButton.styleFrom(
      backgroundColor: AppColors.surface2,
      foregroundColor: gold,
    ),
    icon: Icon(icon, size: 18),
  );
  Widget _choice(
    String label,
    String value,
    String selected,
    ValueChanged<String> fn,
  ) => ChoiceChip(
    label: Text(label),
    selected: value == selected,
    onSelected: (_) => fn(value),
    selectedColor: gold,
    backgroundColor: AppColors.surface2,
    labelStyle: TextStyle(
      color: value == selected ? AppColors.bg : AppColors.text,
      fontSize: 12,
    ),
    side: BorderSide(color: value == selected ? gold : AppColors.border),
  );

  static const _html = r'''<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1"><style>html,body{margin:0;width:100%;height:100%;overflow:hidden;background:#11100e}canvas{display:block}</style></head><body>
<script src="https://cdn.jsdelivr.net/npm/three@0.160.0/build/three.min.js" integrity="sha384-qOkzR5Ke/XkQxuGVJ9hpFEpDlcoLtWwVYhnJf06cLIZa2vaIptSqaubivErzmD5O" crossorigin="anonymous"></script><script>
let scene,camera,renderer,cake=new THREE.Group(),drag=false,lastX=0;
function init(){scene=new THREE.Scene();scene.background=new THREE.Color(0x11100e);camera=new THREE.PerspectiveCamera(36,innerWidth/innerHeight,.1,100);camera.position.set(7,6,9);camera.lookAt(0,1.35,0);renderer=new THREE.WebGLRenderer({antialias:true});renderer.setPixelRatio(Math.min(devicePixelRatio,2));renderer.setSize(innerWidth,innerHeight);renderer.shadowMap.enabled=true;document.body.appendChild(renderer.domElement);scene.add(new THREE.HemisphereLight(0xffead1,0x38271b,2));let key=new THREE.DirectionalLight(0xffe5c2,3);key.position.set(5,8,6);key.castShadow=true;scene.add(key);let fill=new THREE.PointLight(0xc9a96e,30,25);fill.position.set(-5,4,-4);scene.add(fill);let floor=new THREE.Mesh(new THREE.CircleGeometry(5,64),new THREE.MeshStandardMaterial({color:0x191613,roughness:.8}));floor.rotation.x=-Math.PI/2;floor.position.y=-.12;scene.add(floor);let plate=new THREE.Mesh(new THREE.CylinderGeometry(2.8,2.8,.15,64),new THREE.MeshStandardMaterial({color:0xc9a96e,metalness:.4,roughness:.4}));plate.position.y=0;scene.add(plate);scene.add(cake);updateCake({tiers:2,icing:'ivory',decoration:'pearls',shape:'round'});animate();}
function updateCake(o){while(cake.children.length){let x=cake.children[0];cake.remove(x);x.geometry&&x.geometry.dispose();if(x.material)x.material.dispose();}let palette={ivory:0xf1e8d8,gold:0xc9a96e,rose:0xd99a9a,chocolate:0x56382d,sage:0x9ba88a};let icing=new THREE.MeshPhysicalMaterial({color:palette[o.icing]||palette.ivory,roughness:o.texture==='fondant'?.18:o.texture==='buttercream'?.62:.32,clearcoat:o.texture==='fondant'?.5:.25});let y=.12;for(let i=0;i<o.tiers;i++){let r=1.62-i*.32,h=.88;let geometry;if(o.shape==='square'){geometry=new THREE.BoxGeometry(r*1.75,h,r*1.75);}else if(o.shape==='hexagon'){geometry=new THREE.CylinderGeometry(r,r,h,6);}else if(o.shape==='heart'){let sh=new THREE.Shape();sh.moveTo(0,.35);sh.bezierCurveTo(-.15,.62,-.58,.55,-.62,.2);sh.bezierCurveTo(-.7,-.18,-.32,-.48,0,-.72);sh.bezierCurveTo(.32,-.48,.7,-.18,.62,.2);sh.bezierCurveTo(.58,.55,.15,.62,0,.35);geometry=new THREE.ExtrudeGeometry(sh,{depth:h,bevelEnabled:true,bevelSegments:2,steps:1,bevelSize:.04,bevelThickness:.04});geometry.rotateX(Math.PI/2);geometry.scale(r*2.3,r*2.3,1);}else{geometry=new THREE.CylinderGeometry(r,r,h,64);}let tier=new THREE.Mesh(geometry,icing);tier.position.y=y+h/2;tier.castShadow=true;cake.add(tier);let rim=new THREE.Mesh(new THREE.TorusGeometry(r*.99,.04,10,72),new THREE.MeshStandardMaterial({color:o.decoration==='gold'?0xc9a96e:0xfff6e8,metalness:.4}));rim.rotation.x=Math.PI/2;rim.position.y=y+h*.78;cake.add(rim);if(['pearls','gold'].includes(o.decoration)){for(let n=0;n<18;n++){let a=n*Math.PI*2/18;let bead=new THREE.Mesh(new THREE.SphereGeometry(.06,12,12),new THREE.MeshStandardMaterial({color:o.decoration==='gold'?0xc9a96e:0xfff7e8,metalness:.3}));bead.position.set(Math.cos(a)*(r+.01),y+.18,Math.sin(a)*(r+.01));cake.add(bead);}}else if(o.decoration==='flowers'){for(let n=0;n<6;n++){let a=n*Math.PI*2/6;for(let p=0;p<5;p++){let t=p*Math.PI*2/5;let petal=new THREE.Mesh(new THREE.SphereGeometry(.12,12,12),new THREE.MeshStandardMaterial({color:0xd99a9a}));petal.scale.set(1,.55,1.4);petal.position.set(Math.cos(a)*(r+.02)+Math.cos(t)*.13,y+.48,Math.sin(a)*(r+.02)+Math.sin(t)*.13);cake.add(petal);}}}y+=h*.83;}let topper=new THREE.Mesh(new THREE.SphereGeometry(.12,20,20),new THREE.MeshStandardMaterial({color:0xc9a96e,metalness:.5}));topper.position.y=y+.1;cake.add(topper);let extras=o.toppings||[];for(let k=0;k<extras.length;k++){let color=extras[k]==='fruta'?0xc95a4b:extras[k]==='macarons'?0xd99a9a:extras[k]==='flores naturales'?0xe9c7d0:0xc9a96e;for(let n=0;n<4;n++){let a=n*Math.PI/2+k*.4;let deco=new THREE.Mesh(new THREE.SphereGeometry(.13,16,16),new THREE.MeshStandardMaterial({color,roughness:.35}));deco.position.set(Math.cos(a)*.55,y+.05,Math.sin(a)*.55);cake.add(deco);}}}
window.updateCake=updateCake;document.addEventListener('pointerdown',e=>{drag=true;lastX=e.clientX});document.addEventListener('pointerup',()=>drag=false);document.addEventListener('pointermove',e=>{if(drag){cake.rotation.y+=(e.clientX-lastX)*.01;lastX=e.clientX}});function animate(){requestAnimationFrame(animate);if(!drag)cake.rotation.y+=.0025;renderer.render(scene,camera)}window.addEventListener('resize',()=>{camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight)});init();</script></body></html>''';
}
