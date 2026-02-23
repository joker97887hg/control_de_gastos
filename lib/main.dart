import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'firebase_options.dart';
import 'database_helper.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Control de Gastos',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 84, 31, 97),
        ),
        useMaterial3: true,
      ),
      home: AuthCheck(),
    );
  }
}

class AuthCheck extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Dashboard();
        } else {
          return LoginPage();
        }
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passController = TextEditingController();

  Future login() async {
  try {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: emailController.text.trim(),
      password: passController.text.trim(),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Error al iniciar sesión: $e")),
    );
  }
}

Future register() async {
  try {
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: emailController.text.trim(),
      password: passController.text.trim(),
    );

    // Crear documento de perfil por defecto
    await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
      'email': cred.user!.email,
      'displayName': 'Nuevo usuario',
      'photoUrl': '',
      'notificationsEnabled': true,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Error al registrarse: $e")),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 15, 74, 163),
      body: Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Control de Gastos",
                  style: TextStyle(fontSize: 20),
                ),
                SizedBox(height: 20),
                TextField(
                  controller: emailController,
                  decoration: InputDecoration(labelText: "Email"),
                ),
                TextField(
                  controller: passController,
                  obscureText: true,
                  decoration: InputDecoration(labelText: "Contraseña"),
                ),
                SizedBox(height: 20),
                ElevatedButton(
                  onPressed: login,
                  child: Text("Iniciar Sesión"),
                ),
                TextButton(
                  onPressed: register,
                  child: Text("Registrarse"),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Dashboard extends StatelessWidget {
  final user = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
  backgroundColor: Colors.blue.shade800,
  title: StreamBuilder<DocumentSnapshot>(
    stream: FirebaseFirestore.instance
        .collection('users')
        .doc(FirebaseAuth.instance.currentUser!.uid)
        .snapshots(),
    builder: (context, snap) {
      String name = "Usuario";
      String? photoUrl;

      if (snap.hasData && snap.data!.exists && snap.data!.data() != null) {
        final data = snap.data!.data() as Map<String, dynamic>;
        if (data['displayName'] is String && (data['displayName'] as String).trim().isNotEmpty) {
          name = data['displayName'];
        }
        if (data['photoUrl'] is String && (data['photoUrl'] as String).trim().isNotEmpty) {
          photoUrl = data['photoUrl'];
        }
      }

      return Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.white24,
            backgroundImage: (photoUrl != null) ? NetworkImage(photoUrl) : null,
            child: (photoUrl == null) ? const Icon(Icons.person, color: Colors.white) : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "Hola, $name",
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    },
  ),
  actions: [
    IconButton(
      icon: const Icon(Icons.logout),
      onPressed: () => FirebaseAuth.instance.signOut(),
    ),
  ],
),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        child: Icon(Icons.add),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddExpense(),
            ),
          );
        },
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("expenses")
            .where(
              "user",
              isEqualTo: FirebaseAuth.instance.currentUser!.uid,
            )
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return Center(child: CircularProgressIndicator());
          }

          var docs = snapshot.data!.docs;

          double total = 0;
          for (var doc in docs) {
            total += doc["amount"];
          }

          return Column(
            children: [

              // 🔘 BOTONES
              Padding(
                padding: EdgeInsets.all(10),
                child: Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                      ),
                      icon: Icon(Icons.history),
                      label: Text("Historial"),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                HistoryPage(),
                          ),
                        );
                      },
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                      ),
                      icon: Icon(Icons.settings),
                      label: Text("Configuración"),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                SettingsPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              // 💰 BALANCE
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(20),
                color: Colors.blue.shade100,
                child: Column(
                  children: [
                    Text(
                      "Balance Total",
                      style: TextStyle(fontSize: 18),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "\$${total.toStringAsFixed(2)}",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ],
                ),
              ),

              // 📋 TITULO
              Padding(
                padding: EdgeInsets.all(10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Resumen de Gastos",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              // 📋 LISTA
              Expanded(
                child: ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var data = docs[index];
                    return Card(
                      margin: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: ListTile(
                        title: Text(data["description"]),
                        subtitle:
                            Text("\$${data["amount"]}"),
                        trailing: IconButton(
                          icon: Icon(
                            Icons.delete,
                            color: Colors.red,
                          ),
                          onPressed: () {
                            data.reference.delete();
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),              
            ],
          );
        },
      ),
    );
  }
}

class HistoryPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Historial de Gastos"),
        backgroundColor: Colors.blue,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("expenses")
            .where("user", isEqualTo: uid)
            .orderBy("date", descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          // ✅ 1) ERROR REAL
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                "Error cargando historial:\n${snapshot.error}",
                style: const TextStyle(fontSize: 14),
              ),
            );
          }

          // ✅ 2) CARGANDO
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // ✅ 3) SIN DATOS
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No hay gastos registrados."));
          }

          // ✅ 4) LISTA
          final docs = snapshot.data!.docs;

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final d = docs[index].data() as Map<String, dynamic>;
              final desc = (d["description"] ?? "Sin descripción").toString();
              final amount = d["amount"] ?? 0;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: ListTile(
                  title: Text(desc),
                  subtitle: Text("\$${amount.toString()}"),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool notificationsEnabled = true;
  bool _closing = false; // para animación y estado

  final user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .get();

      if (!mounted) return;

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        final notif = data['notificationsEnabled'];
        if (notif is bool) {
          setState(() => notificationsEnabled = notif);
        }
      }
    } catch (_) {
      // si falla, no bloqueamos la UI
    }
  }

  Future<void> _saveSettings() async {
    if (user == null) return;

    await FirebaseFirestore.instance.collection('users').doc(user!.uid).set(
      {
        'email': user!.email,
        'notificationsEnabled': notificationsEnabled,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> changePassword() async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: user!.email!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Te envié un correo para cambiar tu contraseña.")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al enviar correo: $e")),
      );
    }
  }

  Future<void> _confirmAndClose() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return AlertDialog(
          title: const Text("¿Cerrar la aplicación?"),
          content: const Text(
            "Se guardarán tus cambios (notificaciones) antes de salir.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancelar"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Cerrar"),
            ),
          ],
        );
      },
    );

    if (result != true) return;

    // Animación + guardado + despedida
    setState(() => _closing = true);

    try {
      await _saveSettings();
    } catch (_) {
      // aunque falle el guardado, seguimos (no bloqueamos cierre)
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("¡Hasta luego! 👋 Guardando y cerrando...")),
    );

    // pequeña pausa para que se vea el mensaje/animación
    await Future.delayed(const Duration(milliseconds: 800));

    // Cierra app (Android) / intenta salir (Web/desktop)
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Configuración"),
        backgroundColor: const Color.fromARGB(255, 110, 41, 41),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // 👤 PERFIL
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.blue,
                child: Icon(Icons.person, color: Colors.white),
              ),
              title: const Text("Perfil de Usuario"),
              subtitle: Text("Editar nombre y foto de perfil"),
              trailing: Icon( Icons.edit),

              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EditProfilePage(),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          // 🔔 NOTIFICACIONES (se guarda automático al cerrar; si quieres guardar al instante me dices)
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.notifications, color: Colors.blue),
              title: const Text("Notificaciones"),
              value: notificationsEnabled,
              onChanged: (value) {
                setState(() => notificationsEnabled = value);
              },
            ),
          ),

          const SizedBox(height: 12),

          // CAMBIAR CONTRASEÑA
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock, color: Colors.orange),
              title: const Text("Cambiar Contraseña"),
              subtitle: const Text("Se enviará un correo de recuperación"),
              onTap: changePassword,
            ),
          ),

          const SizedBox(height: 12),

          // CERRAR SESIÓN
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text("Cerrar Sesión"),
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                if (!mounted) return;
                Navigator.pop(context);
              },
            ),
          ),

          const SizedBox(height: 18),

          // CERRAR APP/VENTANA con animación + confirmación + despedida + guardado
          AnimatedScale(
            scale: _closing ? 0.98 : 1.0,
            duration: const Duration(milliseconds: 180),
            child: AnimatedOpacity(
              opacity: _closing ? 0.7 : 1.0,
              duration: const Duration(milliseconds: 180),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.close, color: Colors.black),
                  title: Text(kIsWeb ? "Cerrar ventana" : "Cerrar aplicación"),
                  subtitle: const Text("Guarda cambios antes de salir"),
                  onTap: _closing ? null : _confirmAndClose,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _nameController = TextEditingController();
  Uint8List? _imageBytes;
  bool _saving = false;

  final _user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (_user == null) return;

    final doc = await FirebaseFirestore.instance.collection('users').doc(_user!.uid).get();
    if (!mounted) return;

    if (doc.exists && doc.data() != null) {
      final data = doc.data()!;
      final name = data['displayName'];
      if (name is String) _nameController.text = name;
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();

    // En Android y Web funciona:
    final XFile? file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file == null) return;

    final bytes = await file.readAsBytes();
    setState(() => _imageBytes = bytes);
  }

  Future<String?> _uploadToStorage(Uint8List bytes) async {
  if (_user == null) return null;

  final ref = FirebaseStorage.instance
      .ref()
      .child('profile_photos/${_user!.uid}.jpg');

  // Subimos el archivo
  await ref.putData(
    bytes,
    SettableMetadata(contentType: 'image/jpeg'),
  );

  // SOLO después de subir, pedimos URL
  return await ref.getDownloadURL();
}

Future<void> _saveProfile() async {
  if (_user == null) return;

  setState(() => _saving = true);

  try {
    // 1) Leer perfil actual (para no borrar la foto anterior)
    final userDocRef =
        FirebaseFirestore.instance.collection('users').doc(_user!.uid);

    final current = await userDocRef.get();
    String currentPhotoUrl = "";
    if (current.exists && current.data() != null) {
      final data = current.data() as Map<String, dynamic>;
      if (data['photoUrl'] is String) currentPhotoUrl = data['photoUrl'];
    }

    // 2) Si el usuario eligió imagen, subimos y obtenemos URL
    String finalPhotoUrl = currentPhotoUrl;
    if (_imageBytes != null) {
      final uploadedUrl = await _uploadToStorage(_imageBytes!);
      if (uploadedUrl != null) finalPhotoUrl = uploadedUrl;
    }

    // 3) Guardar en Firestore (nombre + foto (si existe) )
    await userDocRef.set({
      'displayName': _nameController.text.trim(),
      'photoUrl': finalPhotoUrl,
      'email': _user!.email,
      'notificationsEnabled': true,
    }, SetOptions(merge: true));

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Perfil actualizado ✅")),
    );
    Navigator.pop(context);
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Error guardando perfil: $e")),
    );
  } finally {
    if (mounted) setState(() => _saving = false);
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Editar Perfil")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            GestureDetector(
              onTap: _saving ? null : _pickImage,
              child: CircleAvatar(
                radius: 45,
                backgroundColor: Colors.blue.shade200,
                backgroundImage: _imageBytes != null ? MemoryImage(_imageBytes!) : null,
                child: _imageBytes == null
                    ? const Icon(Icons.camera_alt, color: Colors.white, size: 28)
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: "Nombre",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _saveProfile,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(_saving ? "Guardando..." : "Guardar"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AddExpense extends StatefulWidget {

  const AddExpense({super.key});

  @override
  State<AddExpense> createState() => _AddExpenseState();

}



class _AddExpenseState extends State<AddExpense> {


  final descriptionController = TextEditingController();

  final amountController = TextEditingController();

  bool loading = false;



  Future<void> saveExpense() async {

    if (descriptionController.text.isEmpty ||
        amountController.text.isEmpty) {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Completa todos los campos")),
      );

      return;

    }


    setState(() {

      loading = true;

    });


    try {

      final uid = FirebaseAuth.instance.currentUser!.uid;

      final description = descriptionController.text.trim();

      final amount = double.parse(amountController.text);

      final now = DateTime.now();



      // ==========================
      // GUARDAR EN FIREBASE
      // ==========================

      await FirebaseFirestore.instance
          .collection("expenses")
          .add({

        "user": uid,

        "description": description,

        "amount": amount,

        "date": now,

      });



      // ==========================
      // GUARDAR EN SQLITE
      // ==========================

      if (!kIsWeb) {

        await DBHelper.instance.insertExpense(

          userUid: uid,

          description: description,

          amount: amount,

          date: now,

        );

      }



      // ==========================
      // LIMPIAR CAMPOS
      // ==========================

      descriptionController.clear();

      amountController.clear();



      // ==========================
      // MENSAJE
      // ==========================

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gasto guardado correctamente")),
      );



      // ==========================
      // REGRESAR
      // ==========================

      Navigator.pop(context);


    } catch (e) {
      

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );

    }

    setState(() {

      loading = false;

    });

  }




  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: const Text("Agregar Gasto"),
        backgroundColor: Colors.blue,
      ),



      body: Padding(

        padding: const EdgeInsets.all(20),

        child: Column(

          children: [



            TextField(

              controller: descriptionController,

              decoration: const InputDecoration(

                labelText: "Descripción",

                border: OutlineInputBorder(),

              ),

            ),


            const SizedBox(height: 20),



            TextField(

              controller: amountController,

              keyboardType: TextInputType.number,

              decoration: const InputDecoration(

                labelText: "Monto",

                border: OutlineInputBorder(),

              ),

            ),



            const SizedBox(height: 20),



            SizedBox(

              width: double.infinity,

              height: 50,

              child: ElevatedButton(

                onPressed: loading ? null : saveExpense,

                child: loading

                    ? const CircularProgressIndicator(
                        color: Colors.white)
                    : const Text("Guardar Gasto"),

              ),

            ),

          ],

        ),

      ),

    );

  }

}

class ExpenseList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("expenses")
          .where("user",
              isEqualTo: FirebaseAuth.instance.currentUser!.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return CircularProgressIndicator();

        var docs = snapshot.data!.docs;

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index];
            return ListTile(
              title: Text("\$${data["amount"]}"),
              trailing: IconButton(
                icon: Icon(Icons.delete, color: const Color.fromARGB(255, 255, 17, 0)),
                onPressed: () {
                  data.reference.delete();
                },
              ),
            );
          },
        );
      },
    );
  }
}

class ExpenseChart extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("expenses")
          .where("user",
              isEqualTo: FirebaseAuth.instance.currentUser!.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return SizedBox();

        double total = 0;
        for (var doc in snapshot.data!.docs) {
          total += doc["amount"];
        }

        return PieChart(
          PieChartData(
            sections: [
              PieChartSectionData(
                value: total,
                title: "\$${total.toStringAsFixed(2)}",
                color: const Color.fromARGB(255, 33, 150, 243),
              ),
            ],
          ),
        );
      },
    );
  }
}