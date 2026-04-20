import api from './index'

export interface LoginParams {
  email: string
  password: string
}

export interface LoginResponse {
  success: boolean
  message: string
  data: {
    user: {
      id: number
      email: string
      name: string
      avatar: string | null
      status: string
    }
  }
}

// OAuth2 授权响应
export interface OAuthAuthorizeResponse {
  success: boolean
  data: {
    authorize_url: string
    state: string
  }
}

// OAuth2 回调响应
export interface OAuthCallbackResponse {
  success: boolean
  data: {
    user: {
      id: number
      name: string
      email: string
      avatar: string | null
      provider: string
      uid: string
    }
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

  // OAuth2: 获取授权 URL
  oauthAuthorize(provider: string) {
    return api.post<OAuthAuthorizeResponse>(`/auth/oauth/${provider}`)
  },

  // OAuth2: 用 code 换取 token 并登录
  oauthCallback(provider: string, code: string, state: string) {
    return api.post<OAuthCallbackResponse>(`/auth/oauth/${provider}/callback`, {
      code,
      state,
    })
  },
}
