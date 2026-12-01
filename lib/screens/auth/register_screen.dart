import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../providers/supabase_auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _address = TextEditingController();
  final _business = TextEditingController();
  final _location = TextEditingController();
  final _specialty = TextEditingController();
  String _role = 'client';
  bool _hidePassword = true, _hideConfirm = true, _accepted = false, _loading = false;
  static const gold = AppColors.gold;

  @override
  void initState() {
    super.initState();
    _password.addListener(_refreshPasswordRules);
  }

  void _refreshPasswordRules() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    _password.removeListener(_refreshPasswordRules);
    for (final c in [_name,_email,_phone,_password,_confirm,_address,_business,_location,_specialty]) { c.dispose(); }
    super.dispose();
  }

  String? _required(String? v, String label) => v == null || v.trim().length < 2 ? 'Ingresa $label' : null;
  String? _emailValidator(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Ingresa tu correo electrónico';
    return RegExp(r'^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$', caseSensitive: false).hasMatch(value) ? null : 'Escribe un correo válido';
  }
  String? _phoneValidator(String? v) {
    final value = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (value.isEmpty) return 'Ingresa tu teléfono';
    return RegExp(r'^\d{10,15}$').hasMatch(value) ? null : 'Usa entre 10 y 15 dígitos';
  }
  String? _passwordValidator(String? v) {
    final value = v ?? '';
    if (value.length < 8) return 'Usa al menos 8 caracteres';
    if (!RegExp(r'[A-Z]').hasMatch(value) || !RegExp(r'[a-z]').hasMatch(value)) return 'Incluye mayúscula y minúscula';
    if (!RegExp(r'\d').hasMatch(value)) return 'Incluye al menos un número';
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_+=-]').hasMatch(value)) return 'Incluye un carácter especial';
    return null;
  }

  InputDecoration _decoration(String label, IconData icon, {Widget? suffix}) => InputDecoration(
    labelText: label, prefixIcon: Icon(icon, color: gold), suffixIcon: suffix,
    filled: true, fillColor: AppColors.surface2,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: gold, width: 1.5)),
  );

  Widget _field(TextEditingController controller, String label, IconData icon, {String? Function(String?)? validator, TextInputType? keyboard, bool obscure = false, Widget? suffix, TextCapitalization capitalization = TextCapitalization.none}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(controller: controller, validator: validator, keyboardType: keyboard, obscureText: obscure, textCapitalization: capitalization, style: const TextStyle(color: AppColors.cream), decoration: _decoration(label, icon, suffix: suffix)),
  );

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (!_accepted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Acepta los términos y el aviso de privacidad para continuar.')));
      return;
    }
    setState(() => _loading = true);
    final auth = context.read<SupabaseAuthProvider>();
    final ok = await auth.register(
      name: _name.text.trim(), email: _email.text.trim().toLowerCase(), password: _password.text,
      phone: _phone.text.trim(), address: _role == 'client' ? _address.text.trim() : null,
      businessName: _role == 'baker' ? _business.text.trim() : null,
      location: _role == 'baker' ? _location.text.trim() : null,
      specialty: _role == 'baker' ? _specialty.text.trim() : null, role: _role,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(auth.errorMessage ?? 'No se pudo crear la cuenta.'), backgroundColor: AppColors.error));
      return;
    }
    if (auth.isAuthenticated) {
      context.go(_role == 'baker' ? AppRoutes.bakerDashboard : AppRoutes.home);
    } else {
      await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface, title: const Text('Revisa tu correo'),
        content: Text('La cuenta se creó para ${_email.text.trim()}. Si la confirmación está habilitada en Supabase, abre el enlace que recibiste y después inicia sesión.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendido'))],
      ));
      if (mounted) context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bg,
    appBar: AppBar(title: const Text('DAN HEE'), leading: IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back))),
    body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: Form(key: _formKey, child: ListView(padding: const EdgeInsets.fromLTRB(24,20,24,36), children: [
      const Text('Crea tu cuenta', style: TextStyle(color: AppColors.cream, fontSize: 36, fontFamily: 'Cormorant Garamond')),
      const SizedBox(height: 6), const Text('Una experiencia hecha a la medida de tus celebraciones.', style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 24),
      Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppColors.border)), child: Row(children: [
        _roleButton('client','Cliente',Icons.person_outline), _roleButton('baker','Repostero',Icons.storefront_outlined),
      ])),
      const SizedBox(height: 22),
      _field(_name,'Nombre completo',Icons.badge_outlined,validator:(v)=>_required(v,'tu nombre completo'),capitalization:TextCapitalization.words),
      _field(_email,'Correo electrónico',Icons.mail_outline,validator:_emailValidator,keyboard:TextInputType.emailAddress),
      _field(_phone,'Teléfono',Icons.phone_outlined,validator:_phoneValidator,keyboard:TextInputType.phone),
      if (_role == 'client') _field(_address,'Dirección de entrega (opcional)',Icons.location_on_outlined,capitalization:TextCapitalization.sentences),
      if (_role == 'baker') ...[
        _field(_business,'Nombre del negocio o taller',Icons.store_outlined,validator:(v)=>_required(v,'el nombre del negocio'),capitalization:TextCapitalization.words),
        _field(_location,'Ciudad / zona de servicio',Icons.map_outlined,validator:(v)=>_required(v,'tu ubicación'),capitalization:TextCapitalization.words),
        _field(_specialty,'Especialidad',Icons.cake_outlined,validator:(v)=>_required(v,'tu especialidad'),capitalization:TextCapitalization.sentences),
        const Padding(padding: EdgeInsets.only(bottom:14), child: Text('Los perfiles de reposteros quedan pendientes de verificación antes de aparecer como proveedores exclusivos.', style: TextStyle(color:AppColors.muted,fontSize:12,height:1.4))),
      ],
      _field(_password,'Contraseña',Icons.lock_outline,validator:_passwordValidator,obscure:_hidePassword,suffix:IconButton(onPressed:()=>setState(()=>_hidePassword=!_hidePassword),icon:Icon(_hidePassword?Icons.visibility_outlined:Icons.visibility_off_outlined))),
      _field(_confirm,'Confirmar contraseña',Icons.verified_user_outlined,validator:(v)=>v!=_password.text?'Las contraseñas no coinciden':null,obscure:_hideConfirm,suffix:IconButton(onPressed:()=>setState(()=>_hideConfirm=!_hideConfirm),icon:Icon(_hideConfirm?Icons.visibility_outlined:Icons.visibility_off_outlined))),
      Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color:AppColors.surface,borderRadius:BorderRadius.circular(14),border:Border.all(color:AppColors.border)), child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('La contraseña debe incluir:',style:TextStyle(color:AppColors.cream,fontWeight:FontWeight.w600)),
        _rule('8 caracteres como mínimo',_password.text.length>=8),
        _rule('Una mayúscula y una minúscula',RegExp(r'[A-Z]').hasMatch(_password.text)&&RegExp(r'[a-z]').hasMatch(_password.text)),
        _rule('Un número y un símbolo',RegExp(r'\d').hasMatch(_password.text)&&RegExp(r'[!@#$%^&*(),.?":{}|<>_+=-]').hasMatch(_password.text)),
      ])),
      CheckboxListTile(value:_accepted,onChanged:(v)=>setState(()=>_accepted=v??false),contentPadding:EdgeInsets.zero,activeColor:gold,checkColor:AppColors.bg,controlAffinity:ListTileControlAffinity.leading,title:const Text('Acepto los términos y el aviso de privacidad.',style:TextStyle(color:AppColors.text,fontSize:13))),
      const SizedBox(height: 12), SizedBox(height:54,child:ElevatedButton(onPressed:_loading?null:_submit,child:_loading?const SizedBox(width:22,height:22,child:CircularProgressIndicator(strokeWidth:2,color:AppColors.bg)):const Text('CREAR CUENTA'))),
      const SizedBox(height:14), TextButton(onPressed:()=>context.go(AppRoutes.login),child:const Text('¿Ya tienes cuenta? Inicia sesión')),
    ]))))),
  );

  Widget _roleButton(String role,String label,IconData icon) {
    final active = _role == role;
    return Expanded(child: InkWell(borderRadius:BorderRadius.circular(12),onTap:()=>setState(()=>_role=role),child:AnimatedContainer(duration:const Duration(milliseconds:180),padding:const EdgeInsets.symmetric(vertical:14),decoration:BoxDecoration(color:active?gold:Colors.transparent,borderRadius:BorderRadius.circular(12)),child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(icon,size:18,color:active?AppColors.bg:AppColors.muted),const SizedBox(width:8),Text(label,style:TextStyle(color:active?AppColors.bg:AppColors.text,fontWeight:FontWeight.w600))]))));
  }
  Widget _rule(String text,bool valid)=>Padding(padding:const EdgeInsets.only(top:7),child:Row(children:[Icon(valid?Icons.check_circle:Icons.circle_outlined,size:15,color:valid?AppColors.success:AppColors.muted),const SizedBox(width:8),Text(text,style:TextStyle(color:valid?AppColors.success:AppColors.muted,fontSize:12))]));
}
