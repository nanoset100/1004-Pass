# Firestore 컬렉션 구조

## /pass_types/{id}
```
{
  id: string,           // 'bus_1day', 'bus_3day', 'purple_island'
  name: string,         // '1일 자유이용권'
  price: number,        // 8000
  duration_hours: number | null,
  max_rides: number | null,
  description: string,
  is_active: bool
}
```

## /users/{uid}
```
{
  uid: string,          // Firebase Auth UID
  name: string,
  phone: string,
  created_at: Timestamp
}
```

## /passes/{passId}
```
{
  id: string,           // 'SN-20260515-A4F2B3C1'
  user_id: string,      // Firebase Auth UID
  pass_type_id: string,
  status: string,       // 'active' | 'expired' | 'used_up'
  valid_from: Timestamp,
  valid_until: Timestamp,
  rides_used: number,
  max_rides: number | null,
  payment_tid: string | null,
  payment_amount: number,
  created_at: Timestamp
}
```

## /ride_logs/{logId}
```
{
  pass_id: string,
  bus_route: string,
  scanned_at: Timestamp,
  scanned_by: string,   // 기사 기기 ID
  is_offline: bool
}
```

## /bus_routes/{id}
```
{
  id: string,           // '1004'
  name: string,
  description: string,
  is_active: bool
}
```

## /driver_devices/{deviceId}
```
{
  device_id: string,
  pin: string,
  bus_route: string,
  is_active: bool
}
```
