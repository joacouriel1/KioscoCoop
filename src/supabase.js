import { createClient } from '@supabase/supabase-js'

const supabaseUrl = 'https://sjtukagfoovhjkjeihyi.supabase.co'
const supabaseKey = 'sb_publishable_01lrM4ua84ThQRLpNV0FMg_DxVXtoHT'

export const supabase = createClient(supabaseUrl, supabaseKey)
