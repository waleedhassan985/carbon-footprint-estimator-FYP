# 🌱 Carbon Footprint Estimator for Daily Habits

A mobile application designed to help individuals in Pakistan track, understand, and reduce their carbon footprint based on daily activities such as travel, food consumption, and electricity usage.

---

## 📌 Project Overview

This project aims to bridge the awareness gap around climate change by providing users with a **personalized carbon footprint tracking system**. Unlike generic global tools, this application is designed with **localized context and user behavior analysis** in mind.

The system evolves from a simple calculator into a **data-driven behavioral analysis platform**, enabling smarter recommendations over time.

---

## 🎯 Objectives

- Track carbon emissions from **daily user activities**
- Provide **clear visualizations** of environmental impact
- Enable **data collection for behavioral analysis**
- Deliver **personalized recommendations**
- Support **future machine learning integration**

---

## 🏗️ System Architecture

The application follows a layered architecture:

### 1. Input Layer
- Manual inputs:
  - Food consumption
  - Electricity usage
- Semi-automated inputs:
  - GPS-based travel tracking
  - Motion/activity detection via sensors

---

### 2. Processing Layer
- Carbon emission calculation:

CO₂ = Activity Data × Emission Factor

- Activity classification:
- Walking
- Cycling
- Vehicle-based travel (car, bus, etc.)

---

### 3. Data Layer
Stores all user activity records for:
- Historical tracking
- Trend analysis
- Future ML training

#### Example Structure:

User
├── Profile
├── Preferences
├── Records
├── Food Entries
├── Travel Entries
├── Electricity Entries

Each record includes:
- Timestamp
- Activity type
- Input value
- Calculated CO₂ emissions

---

### 4. Intelligence Layer

#### Phase 1 (Current Implementation)
- Rule-based recommendations
- Pattern detection:
  - Daily/weekly trends
  - High-emission behaviors

#### Phase 2 (Future Work)
- Machine Learning models:
  - Behavioral clustering
  - Predictive recommendations
  - Adaptive suggestions based on user habits

---

### 5. UI Layer

#### 🏠 Home Screen
- Quick access to:
  - Food
  - Travel
  - Electricity calculators
- Daily carbon footprint summary

---

#### 📊 Results Screen
- Detailed breakdown:
  - Food emissions
  - Travel emissions
  - Electricity emissions
- Progress indicators
- Historical trends

---

#### 💡 Recommendations Screen
- Phase 1:
  - Static sustainability tips
- Phase 2:
  - Personalized recommendations based on user data

---

#### 🌍 Impact Section
- Total emissions overview
- Progress tracking
- Potential savings insights

---

#### 👤 Profile Screen
- User information
- Preferences
- App settings

---

## 🚗 Travel Tracking (Key Feature)

The system uses **GPS + sensor data** for semi-automated tracking:

### Approach:
- GPS → calculates **distance traveled**
- Speed → estimates **activity type**

| Speed Range | Activity |
|------------|---------|
| 0–5 km/h   | Walking |
| 5–15 km/h  | Cycling |
| 20+ km/h   | Vehicle |

### User Confirmation:
To improve accuracy, the app prompts:
> "What mode of transport did you use?"

---

## ⚡ Carbon Calculation Categories

### 1. Travel
- Distance-based emissions
- Vehicle type input

### 2. Electricity
- Monthly consumption (kWh)
- Based on regional emission factors

### 3. Food
- Diet-based estimation
- Categories (vegetarian, meat-heavy, etc.)

---

## 📈 Key Features

- ✅ Daily carbon footprint tracking  
- ✅ Historical data storage  
- ✅ Visual analytics (charts, progress bars)  
- ✅ Semi-automated travel detection  
- ✅ Personalized recommendation system (planned)  
- ✅ Scalable architecture for ML integration  

---

## 🧠 Future Enhancements

- Machine learning-based recommendations
- Carbon budget system (daily limits)
- Gamification (badges, streaks)
- Social comparison features
- Improved localization for Pakistan:
  - Energy mix
  - Transport data
  - Food patterns

---

## 🛠️ Tech Stack

| Layer        | Technology |
|-------------|----------|
| Frontend     | Kivy / KivyMD |
| Backend      | Flask |
| Database     | Firebase / MongoDB |
| Visualization| Matplotlib / Plotly |
| Language     | Python |

---

## ⚠️ Challenges & Considerations

- GPS accuracy and battery usage
- Limited dataset for ML in early stages
- Ensuring reliable emission factors
- Balancing automation with user input

---

## 🚀 Project Vision

To transform this application from a **basic carbon calculator** into a **behavior-aware sustainability assistant** that actively helps users reduce their environmental impact through data-driven insights.

---

## 📜 License

This project is developed as part of a Final Year Project (FYP) and is intended for academic and research purposes.

---

## 👨‍💻 Contributors

- Hamza Ali  
- Waleed Hassan  
- Tahreem Irshad Fairy  

---

## 🌍 Impact

By enabling individuals to understand their daily emissions, this system contributes to:
- Climate awareness
- Sustainable behavior change
- Reduction in carbon footprint at an individual level


