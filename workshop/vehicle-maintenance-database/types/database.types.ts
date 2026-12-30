export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "17.2"
  }
  public: {
    Tables: {
      ai_conversations: {
        Row: {
          created_at: string
          customer_id: string
          id: string
          title: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          customer_id?: string
          id?: string
          title?: string
        }
        Update: {
          created_at?: string
          customer_id?: string
          id?: string
          title?: string
        }
        Relationships: [
          {
            foreignKeyName: "ai_conversations_customer_id_fkey"
            columns: ["customer_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      ai_messages: {
        Row: {
          content: string
          conversation_id: string
          created_at: string
          disclaimer: string | null
          id: string
          sender_role: string
        }
        ComputedFields: never
        Insert: {
          content: string
          conversation_id: string
          created_at?: string
          disclaimer?: string | null
          id?: string
          sender_role: string
        }
        Update: {
          content?: string
          conversation_id?: string
          created_at?: string
          disclaimer?: string | null
          id?: string
          sender_role?: string
        }
        Relationships: [
          {
            foreignKeyName: "ai_messages_conversation_id_fkey"
            columns: ["conversation_id"]
            isOneToOne: false
            referencedRelation: "ai_conversations"
            referencedColumns: ["id"]
          },
        ]
      }
      appointment_status_history: {
        Row: {
          appointment_id: string
          changed_at: string
          changed_by: string | null
          id: string
          new_status: string
          old_status: string | null
          reason: string | null
        }
        ComputedFields: never
        Insert: {
          appointment_id: string
          changed_at?: string
          changed_by?: string | null
          id?: string
          new_status: string
          old_status?: string | null
          reason?: string | null
        }
        Update: {
          appointment_id?: string
          changed_at?: string
          changed_by?: string | null
          id?: string
          new_status?: string
          old_status?: string | null
          reason?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "appointment_status_history_appointment_id_fkey"
            columns: ["appointment_id"]
            isOneToOne: false
            referencedRelation: "appointments"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "appointment_status_history_changed_by_fkey"
            columns: ["changed_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      appointments: {
        Row: {
          created_at: string
          id: string
          notes: string
          requested_by: string
          scheduled_date: string
          service_type_id: string
          status: string
          status_reason: string | null
          updated_at: string
          vehicle_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: string
          notes?: string
          requested_by?: string
          scheduled_date: string
          service_type_id: string
          status?: string
          status_reason?: string | null
          updated_at?: string
          vehicle_id: string
        }
        Update: {
          created_at?: string
          id?: string
          notes?: string
          requested_by?: string
          scheduled_date?: string
          service_type_id?: string
          status?: string
          status_reason?: string | null
          updated_at?: string
          vehicle_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "appointments_requested_by_fkey"
            columns: ["requested_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "appointments_service_type_id_fkey"
            columns: ["service_type_id"]
            isOneToOne: false
            referencedRelation: "service_types"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "appointments_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicle_service_summary"
            referencedColumns: ["vehicle_id"]
          },
          {
            foreignKeyName: "appointments_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicles"
            referencedColumns: ["id"]
          },
        ]
      }
      knowledge_articles: {
        Row: {
          approval_status: string
          content: string
          created_at: string
          created_by: string
          id: string
          reviewed_at: string | null
          reviewed_by: string | null
          source_reference: string | null
          title: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          approval_status?: string
          content: string
          created_at?: string
          created_by?: string
          id?: string
          reviewed_at?: string | null
          reviewed_by?: string | null
          source_reference?: string | null
          title: string
          updated_at?: string
        }
        Update: {
          approval_status?: string
          content?: string
          created_at?: string
          created_by?: string
          id?: string
          reviewed_at?: string | null
          reviewed_by?: string | null
          source_reference?: string | null
          title?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "knowledge_articles_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "knowledge_articles_reviewed_by_fkey"
            columns: ["reviewed_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      loyalty_transactions: {
        Row: {
          created_at: string
          customer_id: string
          description: string
          id: string
          points: number
          service_record_id: string | null
          transaction_type: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          customer_id: string
          description?: string
          id?: string
          points: number
          service_record_id?: string | null
          transaction_type: string
        }
        Update: {
          created_at?: string
          customer_id?: string
          description?: string
          id?: string
          points?: number
          service_record_id?: string | null
          transaction_type?: string
        }
        Relationships: [
          {
            foreignKeyName: "loyalty_transactions_customer_id_fkey"
            columns: ["customer_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "loyalty_transactions_service_record_id_fkey"
            columns: ["service_record_id"]
            isOneToOne: false
            referencedRelation: "service_records"
            referencedColumns: ["id"]
          },
        ]
      }
      maintenance_reminders: {
        Row: {
          created_at: string
          due_date: string | null
          due_mileage: number | null
          id: string
          rule_id: string
          sent_timestamp: string | null
          status: string
          updated_at: string
          vehicle_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          due_date?: string | null
          due_mileage?: number | null
          id?: string
          rule_id: string
          sent_timestamp?: string | null
          status?: string
          updated_at?: string
          vehicle_id: string
        }
        Update: {
          created_at?: string
          due_date?: string | null
          due_mileage?: number | null
          id?: string
          rule_id?: string
          sent_timestamp?: string | null
          status?: string
          updated_at?: string
          vehicle_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "maintenance_reminders_rule_id_fkey"
            columns: ["rule_id"]
            isOneToOne: false
            referencedRelation: "maintenance_rules"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "maintenance_reminders_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicle_service_summary"
            referencedColumns: ["vehicle_id"]
          },
          {
            foreignKeyName: "maintenance_reminders_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicles"
            referencedColumns: ["id"]
          },
        ]
      }
      maintenance_rules: {
        Row: {
          guidance: string
          id: string
          interval_type: string
          interval_value: number
          is_active: boolean
          part_id: string
          reminder_threshold: number
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          guidance?: string
          id?: string
          interval_type: string
          interval_value: number
          is_active?: boolean
          part_id: string
          reminder_threshold?: number
          updated_at?: string
        }
        Update: {
          guidance?: string
          id?: string
          interval_type?: string
          interval_value?: number
          is_active?: boolean
          part_id?: string
          reminder_threshold?: number
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "maintenance_rules_part_id_fkey"
            columns: ["part_id"]
            isOneToOne: false
            referencedRelation: "parts"
            referencedColumns: ["id"]
          },
        ]
      }
      notifications: {
        Row: {
          appointment_id: string | null
          created_at: string
          customer_id: string
          id: string
          is_read: boolean
          message: string
          promotion_id: string | null
          read_at: string | null
          reminder_id: string | null
          type: string
        }
        ComputedFields: never
        Insert: {
          appointment_id?: string | null
          created_at?: string
          customer_id: string
          id?: string
          is_read?: boolean
          message: string
          promotion_id?: string | null
          read_at?: string | null
          reminder_id?: string | null
          type: string
        }
        Update: {
          appointment_id?: string | null
          created_at?: string
          customer_id?: string
          id?: string
          is_read?: boolean
          message?: string
          promotion_id?: string | null
          read_at?: string | null
          reminder_id?: string | null
          type?: string
        }
        Relationships: [
          {
            foreignKeyName: "notifications_appointment_id_fkey"
            columns: ["appointment_id"]
            isOneToOne: false
            referencedRelation: "appointments"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notifications_customer_id_fkey"
            columns: ["customer_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notifications_promotion_id_fkey"
            columns: ["promotion_id"]
            isOneToOne: false
            referencedRelation: "promotions"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notifications_reminder_id_fkey"
            columns: ["reminder_id"]
            isOneToOne: false
            referencedRelation: "maintenance_reminders"
            referencedColumns: ["id"]
          },
        ]
      }
      parts: {
        Row: {
          created_at: string
          description: string
          id: string
          is_active: boolean
          part_name: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          description?: string
          id?: string
          is_active?: boolean
          part_name: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          description?: string
          id?: string
          is_active?: boolean
          part_name?: string
          updated_at?: string
        }
        Relationships: []
      }
      profiles: {
        Row: {
          created_at: string
          full_name: string
          id: string
          phone: string | null
          role: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          full_name?: string
          id: string
          phone?: string | null
          role?: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          full_name?: string
          id?: string
          phone?: string | null
          role?: string
          updated_at?: string
        }
        Relationships: []
      }
      promotions: {
        Row: {
          created_at: string
          description: string
          end_date: string
          id: string
          is_active: boolean
          start_date: string
          title: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          description?: string
          end_date: string
          id?: string
          is_active?: boolean
          start_date: string
          title: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          description?: string
          end_date?: string
          id?: string
          is_active?: boolean
          start_date?: string
          title?: string
          updated_at?: string
        }
        Relationships: []
      }
      retention_followups: {
        Row: {
          assigned_to: string | null
          created_at: string
          followup_date: string
          followup_type: string
          id: string
          notes: string
          status: string
          updated_at: string
          vehicle_id: string
        }
        ComputedFields: never
        Insert: {
          assigned_to?: string | null
          created_at?: string
          followup_date: string
          followup_type: string
          id?: string
          notes?: string
          status?: string
          updated_at?: string
          vehicle_id: string
        }
        Update: {
          assigned_to?: string | null
          created_at?: string
          followup_date?: string
          followup_type?: string
          id?: string
          notes?: string
          status?: string
          updated_at?: string
          vehicle_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "retention_followups_assigned_to_fkey"
            columns: ["assigned_to"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "retention_followups_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicle_service_summary"
            referencedColumns: ["vehicle_id"]
          },
          {
            foreignKeyName: "retention_followups_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicles"
            referencedColumns: ["id"]
          },
        ]
      }
      service_record_parts: {
        Row: {
          cost: number
          id: string
          part_id: string
          quantity: number
          service_record_id: string
        }
        ComputedFields: never
        Insert: {
          cost: number
          id?: string
          part_id: string
          quantity: number
          service_record_id: string
        }
        Update: {
          cost?: number
          id?: string
          part_id?: string
          quantity?: number
          service_record_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "service_record_parts_part_id_fkey"
            columns: ["part_id"]
            isOneToOne: false
            referencedRelation: "parts"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "service_record_parts_service_record_id_fkey"
            columns: ["service_record_id"]
            isOneToOne: false
            referencedRelation: "service_records"
            referencedColumns: ["id"]
          },
        ]
      }
      service_records: {
        Row: {
          appointment_id: string | null
          created_at: string
          currency: string
          id: string
          mileage: number
          remarks: string
          service_date: string
          service_type_id: string | null
          serviced_by: string
          total_cost: number
          updated_at: string
          vehicle_id: string
        }
        ComputedFields: never
        Insert: {
          appointment_id?: string | null
          created_at?: string
          currency?: string
          id?: string
          mileage: number
          remarks?: string
          service_date?: string
          service_type_id?: string | null
          serviced_by: string
          total_cost?: number
          updated_at?: string
          vehicle_id: string
        }
        Update: {
          appointment_id?: string | null
          created_at?: string
          currency?: string
          id?: string
          mileage?: number
          remarks?: string
          service_date?: string
          service_type_id?: string | null
          serviced_by?: string
          total_cost?: number
          updated_at?: string
          vehicle_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "service_records_appointment_id_vehicle_id_fkey"
            columns: ["appointment_id", "vehicle_id"]
            isOneToOne: false
            referencedRelation: "appointments"
            referencedColumns: ["id", "vehicle_id"]
          },
          {
            foreignKeyName: "service_records_service_type_id_fkey"
            columns: ["service_type_id"]
            isOneToOne: false
            referencedRelation: "service_types"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "service_records_serviced_by_fkey"
            columns: ["serviced_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "service_records_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicle_service_summary"
            referencedColumns: ["vehicle_id"]
          },
          {
            foreignKeyName: "service_records_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicles"
            referencedColumns: ["id"]
          },
        ]
      }
      service_types: {
        Row: {
          description: string
          duration_minutes: number
          id: string
          is_active: boolean
          name: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          description?: string
          duration_minutes?: number
          id?: string
          is_active?: boolean
          name: string
          updated_at?: string
        }
        Update: {
          description?: string
          duration_minutes?: number
          id?: string
          is_active?: boolean
          name?: string
          updated_at?: string
        }
        Relationships: []
      }
      vehicle_mileage_logs: {
        Row: {
          id: string
          mileage: number
          recorded_at: string
          recorded_by: string | null
          source: string
          vehicle_id: string
        }
        ComputedFields: never
        Insert: {
          id?: string
          mileage: number
          recorded_at?: string
          recorded_by?: string | null
          source: string
          vehicle_id: string
        }
        Update: {
          id?: string
          mileage?: number
          recorded_at?: string
          recorded_by?: string | null
          source?: string
          vehicle_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "vehicle_mileage_logs_recorded_by_fkey"
            columns: ["recorded_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "vehicle_mileage_logs_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicle_service_summary"
            referencedColumns: ["vehicle_id"]
          },
          {
            foreignKeyName: "vehicle_mileage_logs_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicles"
            referencedColumns: ["id"]
          },
        ]
      }
      vehicle_parts: {
        Row: {
          condition_notes: string
          condition_status: string
          id: string
          inspected_at: string | null
          last_replaced_date: string | null
          last_replacement_mileage: number | null
          next_replacement_mileage: number | null
          part_id: string
          updated_at: string
          vehicle_id: string
        }
        ComputedFields: never
        Insert: {
          condition_notes?: string
          condition_status?: string
          id?: string
          inspected_at?: string | null
          last_replaced_date?: string | null
          last_replacement_mileage?: number | null
          next_replacement_mileage?: number | null
          part_id: string
          updated_at?: string
          vehicle_id: string
        }
        Update: {
          condition_notes?: string
          condition_status?: string
          id?: string
          inspected_at?: string | null
          last_replaced_date?: string | null
          last_replacement_mileage?: number | null
          next_replacement_mileage?: number | null
          part_id?: string
          updated_at?: string
          vehicle_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "vehicle_parts_part_id_fkey"
            columns: ["part_id"]
            isOneToOne: false
            referencedRelation: "parts"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "vehicle_parts_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicle_service_summary"
            referencedColumns: ["vehicle_id"]
          },
          {
            foreignKeyName: "vehicle_parts_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicles"
            referencedColumns: ["id"]
          },
        ]
      }
      vehicles: {
        Row: {
          archived_at: string | null
          brand: string
          created_at: string
          current_mileage: number
          customer_id: string
          id: string
          is_primary: boolean
          manufacture_year: number
          model: string
          updated_at: string
          vehicle_number: string
        }
        ComputedFields: never
        Insert: {
          archived_at?: string | null
          brand: string
          created_at?: string
          current_mileage?: number
          customer_id: string
          id?: string
          is_primary?: boolean
          manufacture_year: number
          model: string
          updated_at?: string
          vehicle_number: string
        }
        Update: {
          archived_at?: string | null
          brand?: string
          created_at?: string
          current_mileage?: number
          customer_id?: string
          id?: string
          is_primary?: boolean
          manufacture_year?: number
          model?: string
          updated_at?: string
          vehicle_number?: string
        }
        Relationships: [
          {
            foreignKeyName: "vehicles_customer_id_fkey"
            columns: ["customer_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
    }
    Views: {
      loyalty_balances: {
        Row: {
          customer_id: string | null
          points_balance: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "loyalty_transactions_customer_id_fkey"
            columns: ["customer_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      vehicle_health_estimate: {
        Row: {
          estimated_health_score: number | null
          explanation: string | null
          parts_with_known_condition: number | null
          parts_without_condition: number | null
          vehicle_id: string | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "vehicle_parts_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicle_service_summary"
            referencedColumns: ["vehicle_id"]
          },
          {
            foreignKeyName: "vehicle_parts_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicles"
            referencedColumns: ["id"]
          },
        ]
      }
      vehicle_part_condition: {
        Row: {
          condition_notes: string | null
          estimated_condition: string | null
          explanation: string | null
          inspected_at: string | null
          inspected_condition: string | null
          last_replaced_date: string | null
          last_replacement_mileage: number | null
          part_id: string | null
          part_name: string | null
          vehicle_id: string | null
          vehicle_part_id: string | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "vehicle_parts_part_id_fkey"
            columns: ["part_id"]
            isOneToOne: false
            referencedRelation: "parts"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "vehicle_parts_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicle_service_summary"
            referencedColumns: ["vehicle_id"]
          },
          {
            foreignKeyName: "vehicle_parts_vehicle_id_fkey"
            columns: ["vehicle_id"]
            isOneToOne: false
            referencedRelation: "vehicles"
            referencedColumns: ["id"]
          },
        ]
      }
      vehicle_service_summary: {
        Row: {
          current_mileage: number | null
          customer_id: string | null
          last_service_date: string | null
          next_appointment_at: string | null
          next_reminder_date: string | null
          parts_replace_soon: number | null
          parts_unknown: number | null
          vehicle_id: string | null
          vehicle_number: string | null
        }
        ComputedFields: never
        Insert: {
          current_mileage?: number | null
          customer_id?: string | null
          last_service_date?: never
          next_appointment_at?: never
          next_reminder_date?: never
          parts_replace_soon?: never
          parts_unknown?: never
          vehicle_id?: string | null
          vehicle_number?: string | null
        }
        Update: {
          current_mileage?: number | null
          customer_id?: string | null
          last_service_date?: never
          next_appointment_at?: never
          next_reminder_date?: never
          parts_replace_soon?: never
          parts_unknown?: never
          vehicle_id?: string | null
          vehicle_number?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "vehicles_customer_id_fkey"
            columns: ["customer_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
    }
    Functions: {
      at_risk_customers: {
        Args: { p_overdue_days?: number }
        Returns: {
          customer_id: string
          overdue_reminders: number
          vehicle_id: string
          vehicle_number: string
        }[]
      }
      cancel_appointment: {
        Args: { p_appointment_id: string; p_reason?: string }
        Returns: undefined
      }
      complete_service: {
        Args: {
          p_appointment_id?: string
          p_mileage: number
          p_parts?: Json
          p_remarks?: string
          p_service_date?: string
          p_service_type_id?: string
          p_total_cost: number
          p_vehicle_id: string
        }
        Returns: string
      }
      generate_maintenance_reminders: {
        Args: Record<PropertyKey, never>
        Returns: number
      }
      manage_appointment: {
        Args: {
          p_appointment_id: string
          p_reason?: string
          p_scheduled_date?: string
          p_status: string
        }
        Returns: undefined
      }
      set_primary_vehicle: {
        Args: { p_vehicle_id: string }
        Returns: undefined
      }
      workshop_metrics: { Args: Record<PropertyKey, never>; Returns: Json }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  public: {
    Enums: {},
  },
} as const
