import 'package:flutter/material.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              /// 🔹 Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Hello, Student 👋",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  CircleAvatar(
                    backgroundColor: Colors.blue,
                    child: Icon(Icons.person, color: Colors.white),
                  )
                ],
              ),

              const SizedBox(height: 20),

              /// 🔹 Stats Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _statItem("Attendance", "85%"),
                    _statItem("Classes", "5"),
                    _statItem("Alerts", "2"),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              /// 🔹 Quick Access Title
              Text(
                "Quick Access",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 15),

              /// 🔹 Grid Cards
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 2,
                crossAxisSpacing: 15,
                mainAxisSpacing: 15,
                physics: NeverScrollableScrollPhysics(),
                children: [
                  _buildCard(Icons.calendar_month, "Schedule"),
                  _buildCard(Icons.payment, "Payments"),
                  _buildCard(Icons.assignment, "Exams"),
                  _buildCard(Icons.directions_bus, "Transit"),
                ],
              ),

              const SizedBox(height: 25),

              /// 🔹 Campus Pulse
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Campus Pulse",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "View All",
                    style: TextStyle(color: Colors.blue),
                  )
                ],
              ),

              const SizedBox(height: 10),

              /// 🔹 News Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  "New semester schedule released 📢",
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 🔹 Stat Item
  Widget _statItem(String title, String value) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 18,
                color: Colors.white,
                fontWeight: FontWeight.bold)),
        SizedBox(height: 5),
        Text(title, style: TextStyle(color: Colors.white70)),
      ],
    );
  }

  /// 🔹 Card Widget
  Widget _buildCard(IconData icon, String title) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 30, color: Colors.blue),
          SizedBox(height: 10),
          Text(title, style: TextStyle(fontWeight: FontWeight.w500))
        ],
      ),
    );
  }
}