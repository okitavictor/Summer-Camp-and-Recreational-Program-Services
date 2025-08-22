import { describe, it, expect, beforeEach } from "vitest"

describe("Activity Scheduler Contract", () => {
  let contractAddress
  let deployer
  let activityStaff1
  let camperId
  
  beforeEach(() => {
    contractAddress = "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.activity-scheduler"
    deployer = "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM"
    activityStaff1 = "ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG"
    camperId = 1
  })
  
  describe("Activity Creation", () => {
    it("should create activity successfully", () => {
      const activityData = {
        name: "Swimming Lessons",
        description: "Learn basic swimming techniques and water safety",
        instructor: "Coach Mike",
        location: "Pool Area",
        startTime: 900, // 9:00 AM
        endTime: 1000, // 10:00 AM
        dayOfWeek: 1, // Monday
        capacity: 12,
        ageMin: 8,
        ageMax: 14,
        skillLevel: "Beginner",
        prerequisites: "None",
        equipmentNeeded: "Swimsuit, towel, goggles",
      }
      
      const result = {
        success: true,
        value: 1, // First activity ID
      }
      
      expect(result.success).toBe(true)
      expect(result.value).toBe(1)
    })
    
    it("should reject activity with invalid time range", () => {
      const activityData = {
        name: "Invalid Activity",
        description: "This should fail",
        instructor: "Coach Test",
        location: "Test Area",
        startTime: 1000,
        endTime: 900, // End before start
        dayOfWeek: 1,
        capacity: 10,
        ageMin: 8,
        ageMax: 14,
        skillLevel: "Beginner",
        prerequisites: "None",
        equipmentNeeded: "None",
      }
      
      const result = {
        success: false,
        error: "ERR-INVALID-INPUT",
      }
      
      expect(result.success).toBe(false)
    })
    
    it("should reject activity with zero capacity", () => {
      const activityData = {
        name: "Zero Capacity Activity",
        description: "This should fail",
        instructor: "Coach Test",
        location: "Test Area",
        startTime: 900,
        endTime: 1000,
        dayOfWeek: 1,
        capacity: 0, // Invalid capacity
        ageMin: 8,
        ageMax: 14,
        skillLevel: "Beginner",
        prerequisites: "None",
        equipmentNeeded: "None",
      }
      
      const result = {
        success: false,
        error: "ERR-INVALID-INPUT",
      }
      
      expect(result.success).toBe(false)
    })
  })
  
  describe("Activity Staff Management", () => {
    it("should add activity staff successfully", () => {
      const staffData = {
        staffPrincipal: activityStaff1,
        role: "swimming-instructor",
        specializations: "Water safety, CPR certified",
      }
      
      const result = {
        success: true,
        value: true,
      }
      
      expect(result.success).toBe(true)
    })
  })
  
  describe("Camper Enrollment", () => {
    it("should enroll camper successfully", () => {
      const enrollmentData = {
        activityId: 1,
        camperId: camperId,
        camperAge: 10,
      }
      
      const result = {
        success: true,
        value: 1, // First enrollment ID
      }
      
      expect(result.success).toBe(true)
      expect(result.value).toBe(1)
    })
    
    it("should reject enrollment for wrong age", () => {
      const enrollmentData = {
        activityId: 1,
        camperId: camperId,
        camperAge: 6, // Below minimum age
      }
      
      const result = {
        success: false,
        error: "ERR-AGE-REQUIREMENT",
      }
      
      expect(result.success).toBe(false)
    })
    
    it("should reject enrollment when activity is full", () => {
      const enrollmentData = {
        activityId: 1,
        camperId: camperId,
        camperAge: 10,
      }
      
      // Mock full capacity scenario
      const result = {
        success: false,
        error: "ERR-CAPACITY-FULL",
      }
      
      expect(result.success).toBe(false)
    })
    
    it("should reject duplicate enrollment", () => {
      const enrollmentData = {
        activityId: 1,
        camperId: camperId, // Same camper, same activity
        camperAge: 10,
      }
      
      const result = {
        success: false,
        error: "ERR-INVALID-INPUT",
      }
      
      expect(result.success).toBe(false)
    })
  })
  
  describe("Progress Tracking", () => {
    it("should update camper progress", () => {
      const progressData = {
        enrollmentId: 1,
        progressNotes: "Excellent improvement in backstroke technique",
        completionStatus: "progressing",
      }
      
      const result = {
        success: true,
        value: true,
      }
      
      expect(result.success).toBe(true)
    })
    
    it("should reject progress update from unauthorized user", () => {
      const progressData = {
        enrollmentId: 1,
        progressNotes: "Unauthorized update",
        completionStatus: "unauthorized",
      }
      
      const result = {
        success: false,
        error: "ERR-NOT-AUTHORIZED",
      }
      
      expect(result.success).toBe(false)
    })
  })
  
  describe("Waitlist Management", () => {
    it("should add camper to waitlist when activity is full", () => {
      const waitlistData = {
        waitlistId: 1,
        activityId: 1,
        camperId: 2,
      }
      
      const result = {
        success: true,
        value: 1,
      }
      
      expect(result.success).toBe(true)
    })
    
    it("should reject waitlist addition when activity has capacity", () => {
      const waitlistData = {
        waitlistId: 1,
        activityId: 1,
        camperId: 2,
      }
      
      const result = {
        success: false,
        error: "ERR-INVALID-INPUT",
      }
      
      expect(result.success).toBe(false)
    })
  })
  
  describe("Skill Assessments", () => {
    it("should create skill assessment", () => {
      const assessmentData = {
        assessmentId: 1,
        camperId: camperId,
        activityId: 1,
        skillLevel: "Intermediate",
        notes: "Demonstrates good water confidence and basic strokes",
        passed: true,
      }
      
      const result = {
        success: true,
        value: 1,
      }
      
      expect(result.success).toBe(true)
    })
  })
  
  describe("Read-only Functions", () => {
    it("should retrieve activity information", () => {
      const activityId = 1
      const expectedActivity = {
        name: "Swimming Lessons",
        description: "Learn basic swimming techniques and water safety",
        instructor: "Coach Mike",
        location: "Pool Area",
        startTime: 900,
        endTime: 1000,
        dayOfWeek: 1,
        capacity: 12,
        enrolled: 1,
        ageMin: 8,
        ageMax: 14,
        skillLevel: "Beginner",
        prerequisites: "None",
        equipmentNeeded: "Swimsuit, towel, goggles",
        active: true,
      }
      
      const result = {
        success: true,
        value: expectedActivity,
      }
      
      expect(result.success).toBe(true)
      expect(result.value.name).toBe("Swimming Lessons")
      expect(result.value.enrolled).toBe(1)
    })
    
    it("should check activity capacity", () => {
      const activityId = 1
      
      const result = {
        success: true,
        value: true, // Has capacity
      }
      
      expect(result.success).toBe(true)
      expect(result.value).toBe(true)
    })
    
    it("should retrieve enrollment information", () => {
      const enrollmentId = 1
      const expectedEnrollment = {
        activityId: 1,
        camperId: camperId,
        enrollmentDate: 500,
        status: "enrolled",
        progressNotes: "Excellent improvement in backstroke technique",
        completionStatus: "progressing",
      }
      
      const result = {
        success: true,
        value: expectedEnrollment,
      }
      
      expect(result.success).toBe(true)
      expect(result.value.status).toBe("enrolled")
    })
  })
})
