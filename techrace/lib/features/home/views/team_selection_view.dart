import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../controllers/home_controller.dart';

class TeamSelectionView extends StatefulWidget {
  final Map<String, dynamic> power;
  const TeamSelectionView({required this.power});

  @override
  _TeamSelectionViewState createState() => _TeamSelectionViewState();
}

class _TeamSelectionViewState extends State<TeamSelectionView> {
  final HomeController controller = Get.find<HomeController>();
  final TextEditingController searchCtrl = TextEditingController();
  var filteredTeams = <Map<String, dynamic>>[].obs;

  @override
  void initState() {
    super.initState();
    filteredTeams.value = controller.leaderboardData.where((t) => t['state'] == 'Playing').toList();
  }

  void filterTeams(String query) {
    if (query.isEmpty) {
      filteredTeams.value = controller.leaderboardData.where((t) => t['state'] == 'Playing').toList();
    } else {
      filteredTeams.value = controller.leaderboardData.where((team) {
        return team['name'].toString().toLowerCase().contains(query.toLowerCase()) ||
               team['id'].toString().toLowerCase().contains(query.toLowerCase());
      }).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Determine color from power data
    final Color powerColor = widget.power['color'];
    final int powerCost = widget.power['cost'];

    return Scaffold(
      backgroundColor: Color(0xFF050B14),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text("SELECT TARGET", style: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // HEADER: Power Info
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(15),
            color: powerColor.withOpacity(0.2),
            child: Column(
              children: [
                Text("DEPLOYING: ${widget.power['name']}", style: GoogleFonts.orbitron(color: powerColor, fontSize: 18.sp, fontWeight: FontWeight.bold)),
                
                // Show Dynamic Points Balance Here too if you like
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("COST: $powerCost PTS", style: GoogleFonts.rajdhani(color: Colors.white70)),
                    SizedBox(width: 10),
                    Obx(() => Text(
                      "(YOU HAVE: ${controller.points.value})", 
                      style: TextStyle(
                        color: controller.points.value >= powerCost ? Colors.greenAccent : Colors.redAccent,
                        fontSize: 12.sp
                      )
                    )),
                  ],
                ),
              ],
            ),
          ),
          
          // SEARCH BAR
          Padding(
            padding: EdgeInsets.all(15),
            child: TextField(
              controller: searchCtrl,
              onChanged: filterTeams,
              style: TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white10,
                hintText: "Search Team Name or ID...",
                hintStyle: TextStyle(color: Colors.white30),
                prefixIcon: Icon(Icons.search, color: powerColor),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
          ),

          // TEAM LIST
          Expanded(
            child: Obx(() => ListView.separated(
              itemCount: filteredTeams.length,
              separatorBuilder: (_,__) => Divider(color: Colors.white10),
              itemBuilder: (context, index) {
                var team = filteredTeams[index];
                if (team['id'] == "me") return SizedBox(); // Don't attack yourself

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.white10,
                    child: Text(team['id'][1], style: TextStyle(color: Colors.white)), // First letter of ID
                  ),
                  title: Text(team['name'], style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 18.sp, fontWeight: FontWeight.bold)),
                  subtitle: Text("ID: ${team['id']}", style: TextStyle(color: Colors.white54)),
                  
                  // --- UPDATED BUTTON LOGIC ---
                  trailing: Obx(() {
                    bool canAfford = controller.points.value >= powerCost;
                    bool canAttack = (team['state']?.toString() ?? '') == 'Playing';
                    
                    return ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (canAfford && canAttack) ? powerColor : Colors.grey.withOpacity(0.3),
                        foregroundColor: (canAfford && canAttack) ? Colors.black : Colors.white38,
                      ),
                      onPressed: (canAfford && canAttack) 
                          ? () => controller.executePowerUp(widget.power, team) 
                          : null,
                      child: Text(
                        canAttack ? (canAfford ? "ATTACK" : "NO FUNDS") : "FINISHED",
                        style: GoogleFonts.orbitron(fontWeight: FontWeight.bold)
                      ),
                    );
                  }),
                );
              },
            )),
          ),
        ],
      ),
    );
  }
}