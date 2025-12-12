import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:provider/provider.dart';
import '../models/jadwal.dart';
import '../providers/jadwal_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/guru_provider.dart';
import '../widgets/custom_input.dart';
import '../widgets/empty_state.dart';

class JadwalCrudPage extends StatefulWidget {
  const JadwalCrudPage({super.key});

  @override
  State<JadwalCrudPage> createState() => _JadwalCrudPageState();
}

class _JadwalCrudPageState extends State<JadwalCrudPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<JadwalProvider>(context, listen: false).loadJadwal();
      Provider.of<GuruProvider>(context, listen: false).loadGuru();
    });
  }

  void _showFormDialog({Jadwal? jadwal, int? index}) {
    final formKey = GlobalKey<FormState>();
    final guruProvider = Provider.of<GuruProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    String? selectedHari = jadwal?.hari;
    String? selectedNip = jadwal?.nip;
    final mataPelajaranController = TextEditingController(text: jadwal?.mataPelajaran ?? '');
    final kelasController = TextEditingController(text: jadwal?.kelas ?? '');
    final jamController = TextEditingController(text: jadwal?.jam ?? '');

    final daftarHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Container(color: Colors.black.withOpacity(0.3)),
            ),
          ),
          Center(
            child: AlertDialog(
              title: Text(jadwal == null ? 'Tambah Jadwal' : 'Edit Jadwal'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: StatefulBuilder(
                    builder: (context, setDialogState) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Dropdown Hari
                          DropdownButtonFormField<String>(
                            value: selectedHari,
                            decoration: const InputDecoration(
                              labelText: 'Hari',
                              border: OutlineInputBorder(borderRadius: BorderRadius.zero),
                            ),
                            items: daftarHari.map((hari) {
                              return DropdownMenuItem(value: hari, child: Text(hari));
                            }).toList(),
                            onChanged: (value) {
                              setDialogState(() {
                                selectedHari = value;
                              });
                            },
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Pilih hari';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Dropdown NIP Guru (HANYA UNTUK ADMIN)
                          if (authProvider.currentRole == 'Admin')
                            Column(
                              children: [
                                DropdownButtonFormField<String>(
                                  value: selectedNip,
                                  decoration: const InputDecoration(
                                    labelText: 'Pilih Guru Pengampu',
                                    border: OutlineInputBorder(borderRadius: BorderRadius.zero),
                                  ),
                                  items: guruProvider.guruList.isEmpty
                                      ? [
                                          const DropdownMenuItem(
                                            value: null,
                                            enabled: false,
                                            child: Text('Tidak ada data guru'),
                                          )
                                        ]
                                      : guruProvider.guruList.map((guru) {
                                          return DropdownMenuItem(
                                            value: guru.nip,
                                            child: Text('${guru.nip} - ${guru.nama}'),
                                          );
                                        }).toList(),
                                  onChanged: guruProvider.guruList.isEmpty
                                      ? null
                                      : (value) {
                                          setDialogState(() {
                                            selectedNip = value;
                                          });
                                        },
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Pilih guru pengampu';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                              ],
                            ),

                          // Input Mata Pelajaran
                          CustomInput(
                            label: 'Mata Pelajaran',
                            controller: mataPelajaranController,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Mata Pelajaran tidak boleh kosong';
                              }
                              return null;
                            },
                          ),
                          
                          CustomInput(
                            label: 'Kelas',
                            controller: kelasController,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Kelas tidak boleh kosong';
                              }
                              return null;
                            },
                          ),
                          
                          CustomInput(
                            label: 'Jam (contoh: 08:00 - 09:30)',
                            controller: jamController,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Jam tidak boleh kosong';
                              }
                              return null;
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      final provider = Provider.of<JadwalProvider>(context, listen: false);
                      final authProvider = Provider.of<AuthProvider>(context, listen: false);
                      final guruProvider = Provider.of<GuruProvider>(context, listen: false);
                      
                      // Jika guru yang login, otomatis gunakan NIP guru tersebut
                      final nipGuru = authProvider.currentRole == 'Guru' 
                          ? authProvider.currentUserId 
                          : selectedNip;
                      
                      // Cari nama guru berdasarkan NIP
                      final guru = guruProvider.guruList.firstWhere(
                        (g) => g.nip == nipGuru,
                        orElse: () => guruProvider.guruList.first,
                      );
                      
                      final newJadwal = Jadwal(
                        hari: selectedHari!,
                        jam: jamController.text,
                        mataPelajaran: mataPelajaranController.text,
                        guruPengampu: guru.nama,
                        kelas: kelasController.text,
                        nip: nipGuru,
                      );

                      if (index == null) {
                        await provider.addJadwal(newJadwal);
                      } else {
                        await provider.updateJadwal(index, newJadwal);
                      }

                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              jadwal == null
                                  ? 'Jadwal berhasil ditambahkan'
                                  : 'Jadwal berhasil diupdate',
                            ),
                            backgroundColor: Theme.of(context).primaryColor,
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(int index, String mataPelajaran) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Container(color: Colors.black.withOpacity(0.3)),
            ),
          ),
          Center(
            child: AlertDialog(
              title: const Text('Konfirmasi Hapus'),
              content: Text('Apakah Anda yakin ingin menghapus jadwal $mataPelajaran?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final provider = Provider.of<JadwalProvider>(context, listen: false);
                    await provider.deleteJadwal(index);
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Jadwal berhasil dihapus'),
                          backgroundColor: Theme.of(context).colorScheme.error,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
                  child: const Text('Hapus'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<JadwalProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    
    // Filter jadwal berdasarkan role
    final filteredJadwalList = authProvider.currentRole == 'Guru'
        ? provider.jadwalList.where((jadwal) => jadwal.nip == authProvider.currentUserId).toList()
        : provider.jadwalList;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Pelajaran'),
      ),
      body: filteredJadwalList.isEmpty
          ? EmptyState(
              icon: Icons.schedule,
              message: authProvider.currentRole == 'Guru'
                  ? 'Belum ada jadwal yang Anda ampu'
                  : 'Belum ada jadwal pelajaran',
              actionText: 'Tambah Jadwal',
              onActionPressed: () => _showFormDialog(),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filteredJadwalList.length,
              itemBuilder: (context, index) {
                final jadwal = filteredJadwalList[index];
                // Cari index asli di jadwalList untuk update/delete
                final originalIndex = provider.jadwalList.indexOf(jadwal);
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      color: Theme.of(context).primaryColor,
                      child: Text(
                        jadwal.hari.substring(0, 1),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(jadwal.mataPelajaran),
                    subtitle: Text(
                      '${jadwal.hari}, ${jadwal.jam}\nKelas: ${jadwal.kelas}\nGuru: ${jadwal.guruPengampu}',
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton(
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, size: 20),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, size: 20, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Hapus', style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ],
                      onSelected: (value) {
                        if (value == 'edit') {
                          _showFormDialog(jadwal: jadwal, index: originalIndex);
                        } else if (value == 'delete') {
                          _confirmDelete(originalIndex, jadwal.mataPelajaran);
                        }
                      },
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showFormDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
