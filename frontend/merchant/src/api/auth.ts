import api from './index'

export interface LoginParams {
  email: string
  password: string
}

export interface Merchant {
  id: number
  code: string
  name: string
  logo: string | null
}

export interface LoginResponse {
  success: boolean
  message: string
  data: {
    user: {
      id: number
      email: string
      name: string
      phone: string | null
      avatar: string | null
      status: string
    }
    merchants: Merchant[]
    primary_merchant: Merchant | null
  }
}

export const authApi = {
  login(params: LoginParams) {
    return api.post<LoginResponse>('/auth/sign_in', params)
  },

  logout() {
    return api.delete('/auth/sign_out')
  },

  validateToken() {
    return api.get('/auth/validate_token')
  },
}
