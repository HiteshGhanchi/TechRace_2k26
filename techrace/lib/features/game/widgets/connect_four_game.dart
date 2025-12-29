import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ConnectFourGame extends StatefulWidget {
  final VoidCallback onClose;
  const ConnectFourGame({Key? key, required this.onClose}) : super(key: key);

  @override
  _ConnectFourGameState createState() => _ConnectFourGameState();
}

class _ConnectFourGameState extends State<ConnectFourGame> {
  // Game Config
  static const int rows = 6;
  static const int cols = 5; // As requested "5 rods"
  
  // 0 = Empty, 1 = Red (Player 1), 2 = Yellow (Player 2)
  List<List<int>> board = List.generate(rows, (i) => List.filled(cols, 0));
  int currentPlayer = 1;
  String winner = "";
  bool isGameOver = false;

  void dropPiece(int col) {
    if (isGameOver) return;

    // Find the first empty row from bottom
    for (int row = rows - 1; row >= 0; row--) {
      if (board[row][col] == 0) {
        setState(() {
          board[row][col] = currentPlayer;
          if (checkWin(row, col)) {
            winner = "PLAYER $currentPlayer WINS!";
            isGameOver = true;
          } else {
            // Switch Player
            currentPlayer = (currentPlayer == 1) ? 2 : 1;
          }
        });
        return;
      }
    }
  }

  bool checkWin(int row, int col) {
    int player = board[row][col];

    // Helper to count consecutive pieces
    bool checkDirection(int dx, int dy) {
      int count = 1;
      // Check forward
      for (int i = 1; i < 4; i++) {
        int r = row + i * dy, c = col + i * dx;
        if (r < 0 || r >= rows || c < 0 || c >= cols || board[r][c] != player) break;
        count++;
      }
      // Check backward
      for (int i = 1; i < 4; i++) {
        int r = row - i * dy, c = col - i * dx;
        if (r < 0 || r >= rows || c < 0 || c >= cols || board[r][c] != player) break;
        count++;
      }
      return count >= 4;
    }

    return checkDirection(1, 0) || // Horizontal
           checkDirection(0, 1) || // Vertical
           checkDirection(1, 1) || // Diagonal /
           checkDirection(1, -1);  // Diagonal \
  }

  void resetGame() {
    setState(() {
      board = List.generate(rows, (i) => List.filled(cols, 0));
      currentPlayer = 1;
      winner = "";
      isGameOver = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF121827).withValues(alpha: 0.95),
      body: Stack(
        children: [
          // --- HEADER & CLOSE ---
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.white, size: 30),
                    onPressed: widget.onClose,
                  ),
                  Text(
                    "NEON CONNECT 4",
                    style: GoogleFonts.orbitron(color: Color(0xFF66fcf1), fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: Icon(Icons.refresh, color: Colors.white, size: 30),
                    onPressed: resetGame,
                  ),
                ],
              ),
            ),
          ),

          // --- GAME BOARD ---
          Center(
            child: Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blueGrey[900],
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Color(0xFF2E92DA), width: 2),
                boxShadow: [BoxShadow(color: Color(0xFF2E92DA).withValues(alpha: 0.5), blurRadius: 20)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Columns (Tap targets)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(cols, (colIndex) {
                      return GestureDetector(
                        onTap: () => dropPiece(colIndex),
                        child: Container(
                          color: Colors.transparent, // Hitbox
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(rows, (rowIndex) {
                              int cellState = board[rowIndex][colIndex];
                              return Container(
                                margin: EdgeInsets.all(5.w),
                                width: 50.w,
                                height: 50.w,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.black45, // Empty slot hole
                                  border: Border.all(color: Colors.white12),
                                ),
                                child: cellState == 0 
                                  ? null 
                                  : Container(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: cellState == 1 ? Colors.redAccent : Colors.yellowAccent,
                                        boxShadow: [
                                          BoxShadow(
                                            color: (cellState == 1 ? Colors.red : Colors.yellow).withValues(alpha: 0.6),
                                            blurRadius: 10
                                          )
                                        ]
                                      ),
                                    ).animate().slideY(begin: -5, end: 0, duration: 400.ms, curve: Curves.bounceOut),
                              );
                            }),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),

          // --- CURRENT TURN / WINNER ---
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: isGameOver 
              ? Column(
                  children: [
                    Text(winner, style: GoogleFonts.orbitron(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                    SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: resetGame,
                      style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF2E92DA)),
                      child: Text("PLAY AGAIN", style: TextStyle(color: Colors.white)),
                    )
                  ],
                ).animate().scale()
              : Container(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: currentPlayer == 1 ? Colors.red : Colors.yellow)
                  ),
                  child: Text(
                    "PLAYER $currentPlayer TURN", 
                    style: GoogleFonts.rajdhani(color: currentPlayer == 1 ? Colors.redAccent : Colors.yellowAccent, fontSize: 18, fontWeight: FontWeight.bold)
                  ),
                ),
            ),
          ),
        ],
      ),
    );
  }
}